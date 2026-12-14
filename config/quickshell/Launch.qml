pragma Singleton
import Quickshell
import QtQuick

QtObject {
    // Launch a command inside its own transient systemd user service under
    // app.slice so its cgroup (including child/GPU/renderer processes) is
    // isolated from quickshell.service and gets the clean session environment
    // rather than the AppImage's PATH / XDG_CACHE_HOME overrides.
    function run(command, options) {
        if (!command || command.length === 0) return

        const opts = options || {}
        const args = [
            "systemd-run",
            "--user",
            "--collect",
            "--no-block",
            "--quiet",
            "--slice=app.slice",
            "-p", "ExitType=cgroup"
        ]

        if (opts.workingDirectory && opts.workingDirectory.length > 0) {
            args.push("--working-directory=" + opts.workingDirectory)
        }
        if (opts.description && opts.description.length > 0) {
            const desc = String(opts.description).replace(/[\r\n]+/g, " ").trim()
            if (desc.length > 0) args.push("--description=" + desc)
        }

        args.push("--")
        for (let i = 0; i < command.length; i++) {
            args.push(String(command[i]))
        }

        Quickshell.execDetached(args)
    }
}
