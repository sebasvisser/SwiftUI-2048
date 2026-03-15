//
//  WordleToastView.swift
//  SwiftUI2048
//
//  Toast notification for Wordle game feedback.
//

// TODO: [Compass Design System] Migration needed:
// - Toast text font .system(size:14, weight:.bold) → Font.Compass.bodySmall (15pt Lato)
// - Toast text color .black → Color.Compass.textPrimary (adaptive)
// - Toast background Color.white → Color.Compass.surfaceElevated (adaptive)
// - cornerRadius(4) → CGFloat.CompassRadius.xs (4pt)
// - Shadow → .compassShadow(.sm) navy-based
// - Padding 16/12 → CGFloat.Compass.base / CGFloat.Compass.md
// - Spring animation → Animation.Compass.snappy
// - Padding top 60 → CGFloat.Compass spacing token
// - Add haptic feedback (UINotificationFeedbackGenerator .warning) on error toast
// - Preview background Color.black → Color.Compass.surfacePrimary
// - Support light/dark adaptive theming

import SwiftUI

struct WordleToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 14, weight: .bold))  // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
            .foregroundColor(.black)                   // TODO: [Compass] → Color.Compass.textPrimary (adaptive)
            .padding(.horizontal, 16)                  // TODO: [Compass] → CGFloat.Compass.base
            .padding(.vertical, 12)                    // TODO: [Compass] → CGFloat.Compass.md
            .background(Color.white)                   // TODO: [Compass] → Color.Compass.surfaceElevated
            .cornerRadius(4)                           // TODO: [Compass] → CGFloat.CompassRadius.xs
            .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 2) // TODO: [Compass] → .compassShadow(.sm) navy-based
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
                    .padding(.top, 60) // TODO: [Compass] → appropriate Compass spacing token
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: self.toast != nil) // TODO: [Compass] → Animation.Compass.snappy
                    .zIndex(100)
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
            Color.black.edgesIgnoringSafeArea(.all)
            WordleToastView(message: "Not enough letters")
        }
        .previewLayout(.sizeThatFits)
    }
}
#endif
