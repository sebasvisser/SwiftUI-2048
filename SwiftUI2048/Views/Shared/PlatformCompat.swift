//
//  PlatformCompat.swift
//  SwiftUI2048
//
//  A handful of SwiftUI modifiers that only exist on iOS.
//
//  The macOS target is native AppKit, not Catalyst, so `navigationBarTitleDisplayMode`,
//  the tab-bar toolbar placements and the text-input modifiers are all unavailable
//  there. Rather than sprinkle `#if os(iOS)` through every view, each one gets a
//  neutral name here and becomes a no-op off iOS.
//

import SwiftUI

extension View {

    /// Compact navigation title. No equivalent on macOS, where titles are always
    /// rendered in the window chrome.
    @ViewBuilder
    func inlineNavigationTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    /// Hides the tab bar while a game is on screen, so play is full-bleed.
    @ViewBuilder
    func hidingTabBar() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .tabBar)
        #else
        self
        #endif
    }

    /// Hides the navigation bar, letting the library draw its own header.
    @ViewBuilder
    func hidingNavigationBar() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }

    /// Lets the tab bar shrink out of the way as the user scrolls.
    @ViewBuilder
    func minimizingTabBarOnScroll() -> some View {
        #if os(iOS)
        self.tabBarMinimizeBehavior(.onScrollDown)
        #else
        self
        #endif
    }

    /// Forces uppercase entry — Wordle wants capitals and no autocorrection.
    @ViewBuilder
    func uppercaseTextEntry() -> some View {
        #if os(iOS)
        self.textInputAutocapitalization(.characters)
        #else
        self
        #endif
    }

    /// A cover that takes the whole screen. macOS has no such presentation, so
    /// there it falls back to a sheet — which is what a battle wants anyway in a
    /// resizable window.
    @ViewBuilder
    func fullScreenCoverCompat<Cover: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Cover
    ) -> some View {
        #if os(iOS)
        self.fullScreenCover(isPresented: isPresented, content: content)
        #else
        self.sheet(isPresented: isPresented, content: content)
        #endif
    }
}
