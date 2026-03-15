//
//  WordleToastView.swift
//  SwiftUI2048
//
//  Toast notification for Wordle game feedback.
//

import SwiftUI

struct WordleToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.Compass.bodySmall)
            .foregroundStyle(Color.Compass.textPrimary)
            .padding(.horizontal, .Compass.base)
            .padding(.vertical, .Compass.md)
            .background(Color.Compass.surfaceElevated)
            .cornerRadius(.CompassRadius.xs)
            .compassShadow(.sm)
    }
}

struct ToastModifier: ViewModifier {
    @Binding var toast: ToastMessage?

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content

            if let toast = toast {
                WordleToastView(message: toast.message)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, .Compass.sectionLg)
                    .animation(.Compass.snappy, value: self.toast != nil)
                    .zIndex(100)
                    .onAppear {
                        if toast.isError {
                            let haptic = UINotificationFeedbackGenerator()
                            haptic.notificationOccurred(.warning)
                        }
                    }
            }
        }
    }
}

extension View {
    func wordleToast(_ toast: Binding<ToastMessage?>) -> some View {
        modifier(ToastModifier(toast: toast))
    }
}

#if DEBUG
struct WordleToastView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.Compass.surfacePrimary.edgesIgnoringSafeArea(.all)
            WordleToastView(message: "Not enough letters")
        }
        .previewLayout(.sizeThatFits)
    }
}
#endif
