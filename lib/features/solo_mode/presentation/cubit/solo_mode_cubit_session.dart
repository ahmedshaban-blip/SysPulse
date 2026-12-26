part of 'solo_mode_cubit.dart';

/// Starting, restoring and keeping a session honest. Split from the selection
/// half so each file stays readable in one sitting.
extension SoloModeCubitSession on SoloModeCubit {
  /// Starts a session. In close mode nothing goes until [confirmed], and the
  /// first call only publishes the plan so the user can read it.
  Future<void> start({bool confirmed = false}) async {
    if (state.isBusy) return;
    emitState(state.copyWith(isBusy: true, clearStatus: true));
    try {
      await _startNow(confirmed: confirmed);
    } catch (_) {
      // A machine that refuses to be read must not leave Start disabled with
      // nothing on screen saying why.
      if (!isClosed) {
        emitState(
          state.copyWith(isBusy: false, statusMessage: strings.startFailed),
        );
      }
    }
  }

  Future<void> _startNow({required bool confirmed}) async {
    final List<SoloProcess> running = await controller.runningProcesses();
    final SoloSession session = state.session.copyWith(isActive: true);

    if (session.mode == SoloMode.close && !confirmed) {
      final Map<String, List<int>> plan = planner.closePlan(running, session);
      if (isClosed) return;
      emitState(
        state.copyWith(
          isBusy: false,
          groups: groupsFrom(running, session),
          session: session.copyWith(closePlan: plan),
          statusMessage: confirmLine(plan, strings),
        ),
      );
      return;
    }

    final List<SoloSkip> skipped = protectedSkips(running, session);
    final Set<String> frozen = <String>{...session.frozen};
    final Set<String> closed = <String>{...session.closed};

    if (session.mode == SoloMode.freeze) {
      final List<String> names = <String>[
        for (final SoloProcess target in planner.targets(running, session))
          if (!frozen.contains(target.executableName)) target.executableName,
      ];
      // One enumeration for the whole batch. Freezing used to re-read the
      // machine once per app, which is what made Start crawl over thirty apps.
      Map<String, bool> results = <String, bool>{};
      if (names.isNotEmpty) {
        try {
          results = await controller.freezeAll(names);
        } catch (_) {
          results = <String, bool>{};
        }
      }
      for (final String name in names) {
        if (results[name] == true) {
          frozen.add(name);
        } else {
          skipped.add(
            SoloSkip(executableName: name, reason: SoloSkipReason.freezeFailed),
          );
        }
      }
      if (names.isEmpty) {
        // Nothing valid to put away. Say that, rather than switching Solo Mode
        // on over zero frozen apps and leaving the user to work it out.
        if (!isClosed) {
          emitState(
            state.copyWith(
              isBusy: false,
              session: state.session.copyWith(isActive: false),
              groups: groupsFrom(running, state.session),
              statusMessage: strings.nothingToFreeze,
            ),
          );
        }
        return;
      }
    } else {
      final Map<String, List<int>> plan = planner.closePlan(running, session);
      for (final MapEntry<String, List<int>> entry in plan.entries) {
        bool anyClosed = false;
        for (final int pid in entry.value) {
          bool ok = false;
          try {
            ok = await controller.close(pid);
          } catch (_) {
            ok = false;
          }
          if (ok) {
            anyClosed = true;
          } else {
            skipped.add(
              SoloSkip(
                executableName: entry.key,
                reason: SoloSkipReason.closeFailed,
              ),
            );
          }
        }
        if (anyClosed) closed.add(entry.key);
      }
    }

    if (isClosed) return;
    final SoloSession next = session.copyWith(
      frozen: frozen,
      closed: closed,
      skipped: skipped,
      startedAt: DateTime.now(),
    );
    emitState(
      state.copyWith(
        isBusy: false,
        session: next,
        groups: groupsFrom(running, next),
        statusMessage: startLine(next, skipped, strings),
      ),
    );
    // On disk, so a restart can still put back what this session froze. A disk
    // that refuses the write must not be reported as a process list failure.
    try {
      await store.saveSession(next);
    } catch (_) {
      // The session is already live in memory; only the restart safety net is
      // lost.
    }
  }

  /// One control puts everything back.
  Future<void> restoreAll() async {
    if (state.isBusy) return;
    emitState(state.copyWith(isBusy: true, clearStatus: true));
    try {
      await _restoreNow();
    } catch (_) {
      if (!isClosed) {
        emitState(
          state.copyWith(
            isBusy: false,
            statusMessage: fillTemplate(
              strings.refusedSuffix,
              <String, String>{
                'names': state.session.frozen.join(', '),
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _restoreNow() async {
    final Set<String> frozen = <String>{...state.session.frozen};
    for (final String name in frozen) {
      try {
        await controller.unfreeze(name);
      } catch (_) {
        // One app that will not come back must not stop the others.
      }
    }
    if (isClosed) return;
    final int restored = frozen.length;
    final SoloSession next = state.session.copyWith(
      isActive: false,
      frozen: <String>{},
      closePlan: const <String, List<int>>{},
      clearStartedAt: true,
    );
    emitState(
      state.copyWith(
        isBusy: false,
        session: next,
        statusMessage: fillTemplate(strings.restoredLine, <String, String>{
          'n': '$restored',
        }),
      ),
    );
    await store.saveSession(next);
    await refresh();
  }

  /// Keeps the session honest while it runs: a child of a kept app is kept, a
  /// newly appeared app is not.
  Future<void> enforce() async {
    final SoloSession session = state.session;
    if (!session.isActive) return;
    final List<SoloProcess> running = await controller.runningProcesses();

    if (session.mode == SoloMode.close) {
      for (final MapEntry<String, List<int>> entry
          in planner.closePlan(running, session).entries) {
        for (final int pid in entry.value) {
          await controller.close(pid);
        }
      }
    } else {
      final Set<String> frozen = <String>{...session.frozen};
      for (final SoloProcess target in planner.targets(running, session)) {
        if (frozen.contains(target.executableName)) continue;
        if (await controller.freeze(target.executableName)) {
          frozen.add(target.executableName);
        }
      }
      if (isClosed) return;
      emitState(
        state.copyWith(
          session: session.copyWith(frozen: frozen),
          groups: groupsFrom(running, session),
        ),
      );
      return;
    }
    if (isClosed) return;
    emitState(state.copyWith(groups: groupsFrom(running, session)));
  }
}
