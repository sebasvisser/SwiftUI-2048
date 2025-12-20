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
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.black)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.white)
            .cornerRadius(4)
            .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 2)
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
                    .padding(.top, 60)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: self.toast != nil)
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
