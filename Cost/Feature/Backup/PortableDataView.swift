import CoreTransferable
import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct PortableDataView: View {
    @Bindable var model: PortableDataViewModel
    @State private var password = ""
    @State private var importKind = PortableDataKind.csv
    @State private var showingImporter = false
    @State private var selectedImport: (url: URL, kind: PortableDataKind)?
    @State private var showingConfirmation = false
    @State private var exportDocument: PortableExportDocument?
    @State private var showingExporter = false

    var body: some View {
        Form {
            Section {
                Button("导出账单 CSV", systemImage: "square.and.arrow.up") { startExport(.csv) }
                    .accessibilityIdentifier("portable.export.csv")
                Button("导入 Cost CSV", systemImage: "square.and.arrow.down") { startImport(.csv) }
                    .accessibilityIdentifier("portable.import.csv")
            } header: {
                Text("账单 CSV")
            } footer: {
                Text("包含账单和引用资料。账户资金、图片、模板和周期规则需用完整备份。")
            }
            Section {
                SecureField("备份密码（可选）", text: $password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("portable.password")
                Button("导出完整备份", systemImage: "archivebox") { startExport(.backup) }
                    .accessibilityIdentifier("portable.export.backup")
                Button("从备份恢复", systemImage: "arrow.counterclockwise") { startImport(.backup) }
                    .accessibilityIdentifier("portable.import.backup")
            } header: {
                Text("完整备份")
            } footer: {
                Text("填写密码可加密新备份。恢复加密备份时需输入原密码。恢复会替换此设备的账本和备份设置。")
            }
            if model.busy { ProgressView("正在处理文件…") }
            if let status = model.status { Text(status).accessibilityIdentifier("portable.status") }
        }
        .disabled(model.busy || exportDocument != nil)
        .navigationTitle("导入与备份")
        .costNavigationChrome()
        .sheet(isPresented: $showingImporter, onDismiss: prepareSelectedImport) {
            PortableImportPicker(contentTypes: importKind == .csv ? [.commaSeparatedText] : [.data]) { url in
                selectedImport = url.map { ($0, importKind) }
                showingImporter = false
            }
        }
        .fileExporter(isPresented: $showingExporter, item: exportDocument,
                      contentTypes: exportDocument.map { [$0.contentType] } ?? []) { result in
            finishExport(result)
        } onCancellation: {
            finishExport(nil)
        }
        .alert(model.preview?.kind == .backup ? "替换当前账本？" : "导入账单？", isPresented: $showingConfirmation) {
            if model.preview?.kind == .backup {
                Button("替换账本", role: .destructive) { Task { await model.apply() } }
            } else {
                Button("导入") { Task { await model.apply() } }
            }
            Button("取消", role: .cancel) { Task { await model.discard() } }
        } message: {
            if let preview = model.preview {
                if preview.kind == .backup {
                    Text("备份含 \(preview.transactions) 笔账单和 \(preview.images) 张图片。当前账本和备份设置将被替换。")
                } else {
                    Text("文件含 \(preview.transactions) 笔账单。相同账单将跳过，出现冲突时整次导入取消。")
                }
            }
        }
        .alert("操作失败", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button("好", role: .cancel) { model.error = nil }
        } message: {
            Text(model.error ?? "")
        }
    }

    private func takePassword(for kind: PortableDataKind) -> String {
        guard kind == .backup else { return "" }
        defer { password = "" }
        return password
    }

    private func startImport(_ kind: PortableDataKind) {
        importKind = kind
        showingImporter = true
    }

    private func prepareSelectedImport() {
        guard let selection = selectedImport else { return }
        selectedImport = nil
        let secret = takePassword(for: selection.kind)
        Task {
            showingConfirmation = await model.prepare(selection.url, kind: selection.kind, password: secret)
        }
    }

    private func startExport(_ kind: PortableDataKind) {
        let secret = takePassword(for: kind)
        Task {
            guard let file = await model.export(kind, password: secret) else { return }
            exportDocument = PortableExportDocument(url: file, kind: kind)
            showingExporter = true
        }
    }

    private func finishExport(_ result: Result<URL, Error>?) {
        guard let document = exportDocument else { return }
        Task {
            await model.finishExport(document.url, result: result)
            exportDocument = nil
        }
    }
}

private struct PortableImportPicker: UIViewControllerRepresentable {
    let contentTypes: [UTType]
    let onSelection: @MainActor (URL?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelection: onSelection)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.shouldShowFileExtensions = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIDocumentPickerViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let onSelection: @MainActor (URL?) -> Void

        init(onSelection: @escaping @MainActor (URL?) -> Void) {
            self.onSelection = onSelection
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onSelection(urls.first)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onSelection(nil)
        }
    }
}

private struct PortableExportDocument: Transferable {
    let url: URL
    let kind: PortableDataKind
    private static let backupType = UTType(exportedAs: "com.personal.cost.backup", conformingTo: .data)

    var contentType: UTType { kind == .csv ? .commaSeparatedText : Self.backupType }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { (document: Self) in
            SentTransferredFile(document.url)
        }
        .suggestedFileName { $0.kind.fileName }
        .exportingCondition { $0.kind == .csv }
        FileRepresentation(exportedContentType: backupType) { (document: Self) in
            SentTransferredFile(document.url)
        }
        .suggestedFileName { $0.kind.fileName }
        .exportingCondition { $0.kind == .backup }
    }
}
