import SwiftUI

struct NotepadCardView: View {
    @EnvironmentObject var notepad: NotepadService
    @State private var localText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Notepad")
                    .font(.system(size: 12, weight: .bold))
                Spacer()
                Text(Date.now, format: .dateTime.month(.abbreviated).day().year())
                    .font(BOOTheme.pixelLabel)
            }
            .foregroundStyle(Color.black.opacity(0.75))

            // Dual path: AppKit editor + SwiftUI fallback binding
            ZStack(alignment: .topLeading) {
                FocusableTextEditor(text: $localText)
                    .frame(minHeight: 120)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.2))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                if localText.isEmpty {
                    Text("Write a note…")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.black.opacity(0.35))
                        .padding(8)
                        .allowsHitTesting(false)
                }
            }

            Text("\(wordCount) words")
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(Color.black.opacity(0.45))
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.notepadCard))
        .onAppear {
            localText = notepad.todayContent
        }
        .onChange(of: localText) { _, newValue in
            notepad.save(newValue)
        }
        .booDisableWritingTools()
    }

    private var wordCount: Int {
        localText.split { $0.isWhitespace || $0.isNewline }.filter { !$0.isEmpty }.count
    }
}
