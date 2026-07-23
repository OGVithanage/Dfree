import SwiftUI

// MARK: - Models

/// Represents a blocked URL entry
struct BlockedSite: Identifiable, Codable, Equatable {
    var id: String { domain }
    let domain: String

    /// Returns the domain and its www-prefixed variant (deduplicated)
    var entries: [String] {
        let d = domain.lowercased().trimmingCharacters(in: .whitespaces)
        guard !d.isEmpty else { return [] }
        let hasWWW = d.hasPrefix("www.")
        let without = hasWWW ? String(d.dropFirst(4)) : d
        return hasWWW ? [d, without] : [d, "www.\(d)"]
    }
}

// MARK: - ContentView

struct ContentView: View {
    @State private var blockedSites: [BlockedSite] = []
    @State private var newSiteInput = ""
    @State private var isBlockingActive = false
    @State private var statusMessage = ""
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var isProcessing = false

    private let sitesKey = "DfreeBlockedSites"
    private let markerStart = "# Dfree Blocked Sites - Start"
    private let markerEnd   = "# Dfree Blocked Sites - End"

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            headerView
                .padding(.horizontal)
                .padding(.top, 20)
                .padding(.bottom, 16)

            addBarView
                .padding(.horizontal)
                .padding(.bottom, 12)

            ZStack {
                if blockedSites.isEmpty {
                    emptyStateView
                } else {
                    siteListView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            bottomControlsView
                .padding(.horizontal)
                .padding(.bottom, 20)
        }
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(.windowBackgroundColor),
                    Color(.controlBackgroundColor)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .alert(alertTitle, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
        .onAppear(perform: loadSites)
    }

    // MARK: - Subviews

    private var headerView: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: isBlockingActive
                                ? [.green, .green.opacity(0.7)]
                                : [Color.gray.opacity(0.5), Color.gray.opacity(0.3)]
                            ),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)
                Image(systemName: isBlockingActive ? "shield.checkered" : "shield")
                    .font(.title2)
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Dfree")
                    .font(.title2)
                    .fontWeight(.bold)
                HStack(spacing: 6) {
                    Circle()
                        .fill(isBlockingActive ? Color.green : Color.secondary)
                        .frame(width: 8, height: 8)
                    Text(isBlockingActive
                         ? "Blocking \(blockedSites.count) site\(blockedSites.count == 1 ? "" : "s")"
                         : "Inactive")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
        }
    }

    private var addBarView: some View {
        HStack(spacing: 10) {
            HStack {
                Image(systemName: "link")
                    .foregroundColor(.secondary)
                    .font(.caption)
                TextField("example.com", text: $newSiteInput)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .disableAutocorrection(true)
                    .onSubmit { addSite() }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.textBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color(.separatorColor), lineWidth: 1)
            )

            Button(action: addSite) {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                    .frame(width: 36, height: 36)
                    .background(newSiteInput.trimmed.isEmpty
                        ? Color.gray.opacity(0.3)
                        : Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .disabled(newSiteInput.trimmed.isEmpty)
            .help("Add site")
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "network.slash")
                .font(.system(size: 44))
                .foregroundColor(.secondary.opacity(0.5))
            Text("No sites blocked yet")
                .font(.headline)
                .foregroundColor(.secondary)
            Text("Type a domain above and press Enter")
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.7))
        }
    }

    private var siteListView: some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(blockedSites) { site in
                    siteRow(site)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private func siteRow(_ site: BlockedSite) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "xmark.circle.fill")
                .font(.title3)
                .foregroundColor(.red.opacity(0.7))

            VStack(alignment: .leading, spacing: 2) {
                Text(site.domain)
                    .font(.body)
                    .fontWeight(.medium)
                Text(site.entries.joined(separator: ", "))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: { removeSite(site) }) {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Color(.controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .help("Remove site")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.textBackgroundColor).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color(.separatorColor).opacity(0.3), lineWidth: 1)
        )
    }

    private var bottomControlsView: some View {
        VStack(spacing: 12) {
            if !statusMessage.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: isProcessing ? "gear" : "info.circle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .transition(.opacity)
            }

            HStack(spacing: 10) {
                Button(action: applyBlocking) {
                    HStack(spacing: 8) {
                        if isProcessing {
                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(width: 16, height: 16)
                        } else {
                            Image(systemName: isBlockingActive
                                  ? "arrow.triangle.2.circlepath"
                                  : "play.fill")
                                .font(.caption)
                        }
                        Text(isBlockingActive ? "Update Hosts" : "Start Blocking")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [.green, .green.opacity(0.8)]),
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(blockedSites.isEmpty || isProcessing)
                .help("Apply blocked sites to /etc/hosts")

                Button(action: stopBlocking) {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                            .font(.caption)
                        Text("Stop")
                            .fontWeight(.semibold)
                    }
                    .frame(width: 80)
                    .padding(.vertical, 12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red.opacity(0.4), lineWidth: 1)
                    )
                    .foregroundColor(.red)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(!isBlockingActive || isProcessing)
                .help("Remove all Dfree entries from /etc/hosts")
            }
        }
    }

    // MARK: - Site Management

    private func addSite() {
        let raw = newSiteInput.trimmed.lowercased()
        guard !raw.isEmpty else { return }

        let cleaned = raw
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "/", with: "")
            .replacingOccurrences(of: " ", with: "")

        guard !cleaned.isEmpty else {
            return showAlert(title: "Invalid URL", message: "Please enter a valid domain.")
        }

        guard !blockedSites.contains(where: { $0.domain == cleaned }) else {
            return showAlert(title: "Already Added",
                             message: "\"\(cleaned)\" is already in your block list.")
        }

        withAnimation(.easeInOut(duration: 0.2)) {
            blockedSites.append(BlockedSite(domain: cleaned))
        }
        newSiteInput = ""
        saveSites()
    }

    private func removeSite(_ site: BlockedSite) {
        withAnimation(.easeInOut(duration: 0.2)) {
            blockedSites.removeAll { $0.id == site.id }
        }
        saveSites()
    }

    // MARK: - Blocking Actions

    private func applyBlocking() {
        guard !blockedSites.isEmpty else { return }
        isProcessing = true
        statusMessage = "Writing to /etc/hosts…"

        let domains = buildAllDomains()

        Task {
            let (success, errorMsg) = await runHostsScript(with: domains, remove: false)
            await MainActor.run {
                isProcessing = false
                if success {
                    isBlockingActive = true
                    statusMessage = "✓ Blocking active — \(blockedSites.count) site\(blockedSites.count == 1 ? "" : "s") blocked"
                } else if let msg = errorMsg,
                          msg.lowercased().contains("cancel") || msg.contains("-128") {
                    statusMessage = "✗ Canceled"
                } else {
                    statusMessage = "✗ Failed"
                    if isRunningInXcode() {
                        showAlert(title: "Admin Access Required",
                                  message: "Dfree needs admin access to modify /etc/hosts.\n\n"
                                    + "Since you're running from Xcode, try building the app and running it directly from Finder instead.\n\n"
                                    + "Error: \(errorMsg ?? "unknown")")
                    } else {
                        showAlert(title: "Permission Required",
                                  message: "Dfree needs admin access to modify /etc/hosts.\n\n"
                                    + "Enter your Mac password when prompted.\n\n"
                                    + "Error: \(errorMsg ?? "unknown")")
                    }
                }
            }
        }
    }

    private func stopBlocking() {
        isProcessing = true
        statusMessage = "Removing Dfree entries…"

        Task {
            let (success, errorMsg) = await runHostsScript(with: [], remove: true)
            await MainActor.run {
                isProcessing = false
                if success {
                    isBlockingActive = false
                    statusMessage = "✓ Blocking stopped — entries removed"
                } else {
                    statusMessage = "✗ Failed"
                    showAlert(title: "Error",
                              message: "Could not remove hosts entries.\n\(errorMsg ?? "unknown error")")
                }
            }
        }
    }

    // MARK: - Shell Script Execution

    /// Runs a shell script with admin privileges using Process + osascript.
    /// This is more reliable than NSAppleScript for triggering the macOS auth dialog.
    private func runHostsScript(with domains: [String], remove: Bool) async -> (Bool, String?) {
        // Write the shell script to a temp file to avoid quoting issues
        let shellScript: String
        if remove {
            shellScript = makeRemoveScript()
        } else {
            shellScript = makeWriteScript(with: domains)
        }

        let tempURL = URL(fileURLWithPath: "/tmp/dfree_hosts_\(UUID().uuidString).sh")
        do {
            try shellScript.write(to: tempURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755],
                                                   ofItemAtPath: tempURL.path)
        } catch {
            return (false, "Failed to write temp script: \(error.localizedDescription)")
        }

        defer { try? FileManager.default.removeItem(at: tempURL) }

        return await withCheckedContinuation { continuation in
            let appleScriptSrc = """
            do shell script "bash '\(tempURL.path)'" with administrator privileges
            """

            let process = Process()
            process.launchPath = "/usr/bin/osascript"
            process.arguments = ["-e", appleScriptSrc]

            let outPipe = Pipe()
            let errPipe = Pipe()
            process.standardOutput = outPipe
            process.standardError = errPipe

            process.terminationHandler = { proc in
                let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: outData, encoding: .utf8) ?? ""
                let errorOutput = String(data: errData, encoding: .utf8) ?? ""

                if proc.terminationStatus == 0 {
                    continuation.resume(returning: (true, output.trimmingCharacters(in: .whitespacesAndNewlines)))
                } else {
                    let msg = errorOutput.trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(returning: (false, msg.isEmpty ? "Exit code \(proc.terminationStatus)" : msg))
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(returning: (false, error.localizedDescription))
            }
        }
    }

    /// Build a shell script that writes blocked domains into /etc/hosts
    private func makeWriteScript(with domains: [String]) -> String {
        let entries = domains.map { "127.0.0.1\t\($0)" }.joined(separator: "\n")
        return """
        #!/bin/bash
        HOSTS="/etc/hosts"
        START="\(markerStart)"
        END="\(markerEnd)"
        TEMP=$(mktemp)
        in_block=0
        while IFS= read -r line; do
            case "$line" in
                *"$START"*) in_block=1 ;;
                *"$END"*)   in_block=0 ;;
                *) [ $in_block -eq 0 ] && echo "$line" >> "$TEMP" ;;
            esac
        done < "$HOSTS"
        echo "" >> "$TEMP"
        echo "$START" >> "$TEMP"
        echo '\(entries)' >> "$TEMP"
        echo "$END" >> "$TEMP"
        echo "" >> "$TEMP"
        cat "$TEMP" > "$HOSTS"
        rm "$TEMP"
        dscacheutil -flushcache 2>/dev/null
        killall -HUP mDNSResponder 2>/dev/null
        echo "OK"
        """
    }

    /// Build a shell script that removes all Dfree entries from /etc/hosts
    private func makeRemoveScript() -> String {
        return """
        #!/bin/bash
        HOSTS="/etc/hosts"
        START="\(markerStart)"
        END="\(markerEnd)"
        TEMP=$(mktemp)
        in_block=0
        while IFS= read -r line; do
            case "$line" in
                *"$START"*) in_block=1 ;;
                *"$END"*)   in_block=0 ;;
                *) [ $in_block -eq 0 ] && echo "$line" >> "$TEMP" ;;
            esac
        done < "$HOSTS"
        cat "$TEMP" > "$HOSTS"
        rm "$TEMP"
        dscacheutil -flushcache 2>/dev/null
        killall -HUP mDNSResponder 2>/dev/null
        echo "OK"
        """
    }

    /// Build list of all unique domains (with and without www)
    private func buildAllDomains() -> [String] {
        var all = [String]()
        for site in blockedSites {
            all.append(contentsOf: site.entries)
        }
        return Array(Set(all)).sorted()
    }

    // MARK: - Alerts

    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }

    /// Check if running from Xcode debugger
    private func isRunningInXcode() -> Bool {
        ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"]?.contains("Xcode") == true
            || ProcessInfo.processInfo.environment["__XCODE_BUILT_PRODUCTS_DIR_PATHS"] != nil
            || CommandLine.arguments.contains("-NSDocumentRevisionsDebugMode")
    }

    // MARK: - Persistence & Status

    private func saveSites() {
        if let data = try? JSONEncoder().encode(blockedSites) {
            UserDefaults.standard.set(data, forKey: sitesKey)
        }
    }

    private func loadSites() {
        if let data = UserDefaults.standard.data(forKey: sitesKey),
           let sites = try? JSONDecoder().decode([BlockedSite].self, from: data) {
            blockedSites = sites
        }
        checkHostsStatus()
    }

    /// Check if our marker is in /etc/hosts to determine blocking state
    private func checkHostsStatus() {
        let process = Process()
        process.launchPath = "/usr/bin/grep"
        process.arguments = ["-q", markerStart, "/etc/hosts"]

        let errPipe = Pipe()
        process.standardError = errPipe

        do {
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                isBlockingActive = true
                statusMessage = "✓ Blocking active — \(blockedSites.count) site\(blockedSites.count == 1 ? "" : "s") blocked"
            }
        } catch {
            // Can't read hosts — just leave as inactive
        }
    }
}

// MARK: - String Trim Helper

extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
