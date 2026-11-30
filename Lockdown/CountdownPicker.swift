import SwiftUI
import UIKit

/// The hours/minutes wheel from the iOS Clock app's Timer tab.
struct CountdownPicker: UIViewRepresentable {
    @Binding var duration: TimeInterval

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .countDownTimer
        picker.preferredDatePickerStyle = .wheels
        picker.minuteInterval = 1
        picker.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        // UIKit ignores the first change unless the value is set after the picker is on screen.
        let start = duration
        DispatchQueue.main.async { picker.countDownDuration = start }
        return picker
    }

    func updateUIView(_ picker: UIDatePicker, context: Context) {
        if abs(picker.countDownDuration - duration) > 1 {
            picker.countDownDuration = duration
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(duration: $duration) }

    final class Coordinator: NSObject {
        let duration: Binding<TimeInterval>
        init(duration: Binding<TimeInterval>) { self.duration = duration }

        @objc func changed(_ picker: UIDatePicker) {
            duration.wrappedValue = picker.countDownDuration
        }
    }
}
