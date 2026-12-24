/// Services SysPulse will not stop, restart or reconfigure on a single click.
///
/// Windows has no API that marks a service as critical, so this curated list is
/// the guardrail. It is deliberately small and boring: kernel brokers, session
/// and logon plumbing, the security stack, and the servicing chain. Everything
/// outside it can be controlled, with a confirmation for anything Microsoft
/// ships.
class WindowsServiceProtectionCatalog {
  const WindowsServiceProtectionCatalog._();

  /// Lower-case service name -> short reason shown in the UI.
  static const Map<String, String> protectedServices = <String, String>{
    // Kernel, session and logon plumbing.
    'rpcss': 'Remote procedure call broker. Windows stops working without it.',
    'dcomlaunch': 'DCOM launcher. Every COM-based app depends on it.',
    'rpcendpointmapper': 'RPC endpoint mapper used to locate services.',
    'samss': 'Security accounts manager. Blocks sign-in if stopped.',
    'lsm': 'Local session manager. Owns every user session.',
    'winlogon': 'Logon and logoff handling.',
    'wininit': 'Session 0 initialisation.',
    'plugplay': 'Plug and play. Devices stop being detected.',
    'power': 'Power policy. Sleep, battery and thermal handling.',
    'eventlog': 'Windows event log. Most diagnostics depend on it.',
    'profsvc': 'User profile service. Profiles fail to load.',
    'brokerinfrastructure': 'Background task broker.',
    'systemeventsbroker': 'Broker for background and maintenance tasks.',
    'coremessaging': 'Cross-app messaging for shell features.',
    'themes': 'Visual styles.',
    'uxsms': 'Session manager for the desktop.',
    'dwm': 'Desktop window manager. The desktop stops drawing.',
    // Network and identity.
    'dhcp': 'DHCP client. Loses the network lease.',
    'dnscache': 'DNS resolver cache.',
    'nsi': 'Network store interface.',
    'netprofm': 'Network location awareness.',
    'nlasvc': 'Network location awareness.',
    'netman': 'Network connections.',
    'wlansvc': 'Wi-Fi. Wireless adapters stop working.',
    'lanmanworkstation': 'SMB client for network shares.',
    'lanmanserver': 'SMB server for shared folders.',
    'iphlpsvc': 'IP helper, used by tunnels and IPv6 transitions.',
    // Security stack.
    'bfe': 'Base filtering engine. The firewall cannot run without it.',
    'mpssvc': 'Windows Defender Firewall.',
    'windefend':
        'Microsoft Defender antivirus. Tamper protection blocks changes.',
    'wdfilter': 'Defender file-system filter driver.',
    'securityhealthservice': 'Windows security health agent.',
    'wscsvc': 'Security center reporting.',
    'cryptsvc': 'Cryptographic services. Signatures and updates fail.',
    'keyiso': 'CNG key isolation.',
    'vaultsvc': 'Credential vault.',
    'gpsvc': 'Group policy client.',
    'appidsvc': 'Application identity, used by AppLocker.',
    // Servicing and installation.
    'wuauserv': 'Windows Update.',
    'bits': 'Background transfer. Updates and Store downloads queue here.',
    'trustedinstaller': 'Windows Modules Installer. Servicing cannot run.',
    'msiserver': 'Windows Installer. MSI install and uninstall fail.',
    'vss': 'Volume shadow copy. Restore points fail.',
    'vds': 'Virtual disk service.',
    'staterepository': 'App model state store.',
    'shellexperiencehost': 'Shell experience host.',
    'schedule': 'Task scheduler. Scheduled tasks stop firing.',
    'sens': 'System event notification for logon triggers.',
    'audiosrv': 'Windows audio.',
    'audioendpointbuilder': 'Audio endpoint builder.',
    'winmgmt': 'WMI. SysPulse and most management tools read through it.',
    'shellhwdetection': 'Hardware detection for the shell.',
  };

  /// The reason a service is protected, or null when it can be controlled.
  static String? reasonFor(String serviceName) =>
      protectedServices[serviceName.trim().toLowerCase()];

  static bool isProtected(String serviceName) => reasonFor(serviceName) != null;
}
