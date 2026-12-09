import AppKit
import Shared
import SwiftUI

struct PopupView: View {
    @EnvironmentObject private var store: UsageStore
    @AppStorage(Language.storageKey) private var language: Language = .fr

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            VStack(alignment: .leading, spacing: 12) {
                gaugeRow(language.t("Session", "Session"), window: store.usage?.session)
                gaugeRow(language.t("Semaine", "Week"), window: store.usage?.week)
            }

            if let error = store.error {
                Text(message(for: error))
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Text(language.t("Rafraîchir toutes les", "Refresh every"))
                    TextField("", value: $store.intervalMinutes, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.center)
                        .frame(width: 38)
                    Stepper("", value: $store.intervalMinutes, in: UsageStore.intervalRange)
                        .labelsHidden()
                    Text("min")
                }
                .disabled(store.autoRefreshDisabled)
                .opacity(store.autoRefreshDisabled ? 0.45 : 1)

                Toggle(language.t("Désactiver le suivi automatique", "Turn off automatic refresh"),
                       isOn: $store.autoRefreshDisabled)
                    .toggleStyle(.checkbox)
            }

            Divider()

            HStack {
                Picker("", selection: $language) {
                    ForEach(Language.allCases) { Text($0.label).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.small)
                .fixedSize()
                Spacer()
                Button(language.t("Quitter", "Quit")) { NSApp.terminate(nil) }
                    .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 300)
        .onChange(of: language) { store.languageDidChange() }
    }

    private var header: some View {
        HStack {
            Text(language.t("Quotas Claude Code", "Claude Code quotas"))
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Button { store.refresh(manual: true) } label: {
                Group {
                    if store.isRefreshing {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13))
                    }
                }
                .frame(width: 22, height: 20)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(store.isRefreshing)
            .help(language.t("Rafraîchir", "Refresh"))
        }
    }

    private func gaugeRow(_ title: String, window: Usage.Window?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                Text(title)
                    .frame(width: 58, alignment: .leading)
                GaugeBar(percent: window?.percent)
                    .frame(height: 8)
                Text(window.map { language.t("\($0.percent) %", "\($0.percent)%") } ?? "–")
                    .monospacedDigit()
                    .frame(width: 42, alignment: .trailing)
            }
            if let reset = window?.resetsAt {
                Text(ResetText.full(reset, language: language))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.leading, 68)
            }
        }
    }

    private func message(for error: UsageError) -> String {
        switch error {
        case .claudeNotFound:
            return language.t("Commande `claude` introuvable. Installe Claude Code.",
                              "Can't find the `claude` command. Install Claude Code.")
        case .noQuota:
            return language.t("Aucun quota trouvé : il faut un abonnement Claude (Pro ou Max).",
                              "No quota found: a Claude subscription (Pro or Max) is required.")
        case .failed:
            return language.t("Impossible de lire les quotas. Réessaie plus tard.",
                              "Couldn't read quotas. Try again later.")
        }
    }
}
