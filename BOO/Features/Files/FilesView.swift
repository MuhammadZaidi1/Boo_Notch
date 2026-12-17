import SwiftUI
import UniformTypeIdentifiers

/// Two drop zones: an AirDrop target (drop = send) and a shelf that holds files for dragging back out.
struct FilesView: View {
    @EnvironmentObject var shelf: FileShelfService
    @State private var airTargeted = false
    @State private var shelfTargeted = false

    var body: some View {
        HStack(spacing: 10) {
            airDropZone.frame(width: 190)
            shelfZone
        }
        .onAppear { shelf.prune() }
    }

    private var airDropZone: some View {
        VStack(spacing: 10) {
            Image(systemName: "airplayaudio").font(.system(size: 26)).foregroundStyle(BOOTheme.primaryText)
            Text("AirDrop").font(.system(size: 13, weight: .semibold)).foregroundStyle(BOOTheme.primaryText)
            if !shelf.items.isEmpty {
                Button("Send shelf (\(shelf.items.count))") { shelf.airDrop(shelf.items) }
                    .buttonStyle(.bordered).controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(DropZoneStyle(targeted: airTargeted))
        .onDrop(of: [.fileURL], isTargeted: $airTargeted) { providers in
            FileShelfService.fileURLs(from: providers) { shelf.airDrop($0) }
            return true
        }
    }

    private var shelfZone: some View {
        Group {
            if shelf.items.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray.and.arrow.down").font(.system(size: 26)).foregroundStyle(BOOTheme.primaryText)
                    Text("Drop files here").font(.system(size: 13, weight: .semibold)).foregroundStyle(BOOTheme.primaryText)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(shelf.items.count) on the shelf — drag them out anywhere")
                            .font(BOOTheme.pixelLabel).foregroundStyle(BOOTheme.secondaryText)
                        Spacer()
                        Button("Clear") { shelf.clear() }.buttonStyle(.plain).font(BOOTheme.pixelLabel).foregroundStyle(BOOTheme.accent)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) { ForEach(shelf.items, id: \.self) { FileChip(url: $0) } }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(14)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(DropZoneStyle(targeted: shelfTargeted))
        .onDrop(of: [.fileURL], isTargeted: $shelfTargeted) { providers in
            FileShelfService.fileURLs(from: providers) { shelf.add($0) }
            return true
        }
    }
}

private struct DropZoneStyle: ViewModifier {
    let targeted: Bool
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.black.opacity(targeted ? 0.55 : 0.3)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(targeted ? BOOTheme.accent : Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
    }
}

private struct FileChip: View {
    @EnvironmentObject var shelf: FileShelfService
    let url: URL

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 48, height: 48)
            Text(url.lastPathComponent).font(.system(size: 10)).lineLimit(1).frame(width: 72).foregroundStyle(BOOTheme.primaryText)
        }
        .overlay(alignment: .topTrailing) {
            Button { shelf.remove(url) } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.white, .black.opacity(0.6)) }
                .buttonStyle(.plain).offset(x: 6, y: -4)
        }
        .onDrag { NSItemProvider(object: url as NSURL) }
        .help(url.path)
    }
}
