import SwiftUI

enum CaptureField {
    case title, place, spot, merchant, amount
}

struct CaptureEditor: View {
    @Bindable var model: CaptureModel
    @FocusState.Binding var focus: CaptureField?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let visible = model.phase == .editing || model.saving
        VStack(spacing: Theme.Space.m) {
            VStack(spacing: 0) {
                CaptureTitle(model: model, focus: $focus)
                classification
                if model.readingFailed {
                    Text("Couldn’t read the photo. Add the details you know and save it.")
                        .font(.subheadline).multilineTextAlignment(.center)
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            .opacity(model.saving ? 0 : 1)

            CaptureLuggageTag(model: model, focus: $focus)
                .rotationEffect(.degrees(visible || reduceMotion ? 0 : -5), anchor: .topLeading)
                .offset(y: visible || reduceMotion ? 0 : 16)
                .animation(reduceMotion ? Motion.reduced : Motion.settle.delay(0.07), value: visible)

            if model.kind.isPaper || model.expiry != nil {
                CapturePaperFields(model: model, focus: $focus)
                    .opacity(model.saving ? 0 : 1)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.bottom, Theme.Space.l)
        .animation(Motion.reduced, value: model.kind.isPaper)
        .animation(Motion.reduced, value: model.saving)
        .opacity(visible ? 1 : 0)
        .animation(Motion.reduced, value: visible)
        .allowsHitTesting(visible && !model.isWriting && !model.saving)
        .accessibilityHidden(!visible || model.saving)
        .overlay(alignment: .top) {
            if model.phase == .scanning {
                ProgressView("Reading photo…")
                    .tint(Theme.accent)
                    .foregroundStyle(Theme.inkSoft)
                    .transition(.opacity)
            }
        }
    }

    private var classification: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
        return layout {
            Menu {
                Picker("Kind", selection: $model.kind) {
                    ForEach(ItemKind.allCases) { kind in Text(kind.label).tag(kind) }
                }
            } label: {
                HStack(spacing: Theme.Space.xs) {
                    Text(model.kind.label)
                    Image(systemName: "chevron.down").font(.caption.bold())
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
            .accessibilityLabel("Kind")
            .accessibilityValue(model.kind.label)
            if !model.draft.tags.isEmpty {
                Text(model.draft.tags.joined(separator: " · "))
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .animation(Motion.reduced, value: model.draft.tags)
            }
            if model.reading {
                ProgressView().controlSize(.small).accessibilityLabel("Reading photo")
            }
        }
        .font(.subheadline)
    }
}

private struct CaptureTitle: View {
    let model: CaptureModel
    @FocusState.Binding var focus: CaptureField?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var typed = ""

    var body: some View {
        let immediate = reduceMotion || voiceOver || model.titleEdited || focus == .title
        let text = Binding(get: { immediate ? model.title : typed }, set: { model.title = $0 })
        TextField(model.title.isEmpty ? "Name this item" : "", text: text, axis: .vertical)
            .font(.display(.title2))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .focused($focus, equals: .title)
            .frame(minHeight: 44)
            .accessibilityLabel("Item name")
            .task(id: model.phase == .editing ? model.title : nil) {
                guard model.phase == .editing else { return }
                guard !immediate else { typed = model.title; return }
                let title = model.title
                // Keep any common prefix as streamed guesses get revised.
                typed = typed.commonPrefix(with: title)
                let suffix = title.dropFirst(typed.count)
                let delay = min(28, 300 / max(1, suffix.count))
                for letter in suffix {
                    guard !Task.isCancelled else { return }
                    typed.append(letter)
                    do { try await Task.sleep(for: .milliseconds(delay)) } catch { return }
                }
            }
    }
}

private struct CaptureLuggageTag: View {
    @Bindable var model: CaptureModel
    @FocusState.Binding var focus: CaptureField?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            HStack(spacing: Theme.Space.s) {
                Circle().fill(Theme.canvas)
                    .stroke(Theme.onButter.opacity(0.27), lineWidth: 3)
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                Text("Where is it?").font(.display(.headline)).accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal, Theme.Space.l)

            if !model.knownPlaces.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: Theme.Space.s) {
                        ForEach(model.knownPlaces, id: \.self) { name in
                            placeButton(name)
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                }
                .scrollIndicators(.hidden)
            }

            VStack(alignment: .leading, spacing: 0) {
                TextField("Place", text: $model.place, prompt: hint("Place, like Hallway"))
                    .font(.body.weight(.semibold))
                    .focused($focus, equals: .place)
                    .submitLabel(.next)
                    .onSubmit { focus = .spot }
                    .frame(minHeight: 44)
                Rectangle().fill(Theme.onButter.opacity(0.22)).frame(height: 1)
                TextField("Spot", text: $model.spot, prompt: hint("Top drawer, left side"))
                    .focused($focus, equals: .spot)
                    .submitLabel(.done)
                    .onSubmit { focus = nil }
                    .frame(minHeight: 44)
            }
            .padding(.horizontal, Theme.Space.m)
        }
        .foregroundStyle(Theme.onButter)
        .tint(Theme.onButter)
        .padding(.top, 18).padding(.bottom, Theme.Space.s)
        .opacity(model.saving ? 0 : 1)
        .animation(Motion.reduced.speed(2), value: model.saving)
        .background(Theme.butter, in: CaptureTagShape(corner: Theme.Radius.m))
        .rotation3DEffect(.degrees(!reduceMotion && model.saving ? 180 : 0), axis: (1, 0, 0), perspective: 0.45)
        .scaleEffect(!reduceMotion && model.saving ? 0.72 : 1)
        .animation(reduceMotion ? Motion.reduced : Motion.snappy, value: model.saving)
        .opacity(model.phase == .tucking || model.phase == .tucked ? 0 : 1)
        .animation(Motion.reduced, value: model.phase)
    }

    private func hint(_ title: String) -> Text {
        Text(title).foregroundStyle(Theme.onButter.opacity(0.68))
    }

    private func placeButton(_ name: String) -> some View {
        let selected = name.localizedCaseInsensitiveCompare(model.place.trimmed) == .orderedSame
        return Button {
            model.place = selected ? "" : name
            focus = nil
        } label: {
            Text(name)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(selected ? Theme.butter : Theme.onButter)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Theme.onButter.opacity(selected ? 1 : 0.09), in: .capsule)
                .frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(CapturePress())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(Motion.reduced, value: selected)
    }
}

private nonisolated struct CaptureTagShape: Shape {
    let corner: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 28, y: 0))
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: 0),
                    tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: corner)
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY),
                    tangent2End: CGPoint(x: 0, y: rect.maxY), radius: corner)
        path.addArc(tangent1End: CGPoint(x: 0, y: rect.maxY),
                    tangent2End: CGPoint(x: 0, y: 0), radius: corner)
        path.addLine(to: CGPoint(x: 0, y: 28))
        path.closeSubpath()
        return path
    }
}

private struct CapturePaperFields: View {
    @Bindable var model: CaptureModel
    @FocusState.Binding var focus: CaptureField?
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            if model.kind == .receipt || model.kind == .warranty || !model.merchant.isEmpty || !model.amount.isEmpty {
                row("Merchant") {
                    TextField("Add merchant", text: $model.merchant)
                        .focused($focus, equals: .merchant)
                        .submitLabel(.next)
                        .onSubmit { focus = .amount }
                }
                Divider()
                row("Amount") {
                    TextField("Add amount", text: $model.amount)
                        .focused($focus, equals: .amount)
                        .keyboardType(.numbersAndPunctuation)
                }
                Divider()
            }
            row("Expiry") {
                if let expiry = model.expiry {
                    HStack(spacing: 0) {
                        DatePicker("Expiry", selection: Binding(get: { expiry }, set: { model.expiry = $0 }),
                                   displayedComponents: .date)
                            .labelsHidden()
                            .tint(Theme.datePickerTint(for: expiry, in: calendar))
                        Button { model.expiry = nil } label: {
                            Image(systemName: "xmark.circle")
                                .frame(width: 44, height: 44).contentShape(.rect)
                        }
                        .accessibilityLabel("Remove date")
                    }
                } else {
                    Button {
                        focus = nil
                        model.expiry = .now
                    } label: {
                        Text("Add date").frame(minHeight: 44).contentShape(.rect)
                    }
                }
            }
            if model.expiry != nil {
                Divider()
                if let reminder = model.reminder() {
                    Toggle(isOn: $model.wantsReminder) {
                        Text(reminder.days == 0 ? "Remind me on the day" : "Remind me \(reminder.days) days before")
                        Text(reminder.date, format: .dateTime.month().day().hour().minute())
                            .font(.footnote).foregroundStyle(Theme.inkSoft)
                    }
                    .tint(Theme.accentFill)
                    .frame(minHeight: 52)
                } else {
                    Text("Choose a later expiry to get a reminder.")
                        .font(.subheadline).foregroundStyle(Theme.inkSoft)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .foregroundStyle(Theme.ink)
    }

    private func row<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            Text(label).foregroundStyle(Theme.inkSoft)
            content().multilineTextAlignment(stacked ? .leading : .trailing)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: stacked ? .leading : .trailing)
        }
        .accessibilityElement(children: .contain)
    }
}
