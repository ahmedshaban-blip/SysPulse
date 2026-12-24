/// Which control the user pressed, and how it actually ended.
///
/// The page shows one result line per action, so "done" is never a claim the
/// services disagree with: a partial disable says how many changed and names
/// the ones Windows kept on, and a failure carries the reason.
enum UpdateActionKind { none, pause, disable, restore }

enum UpdateOutcome { none, success, partial, failure }
