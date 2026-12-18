import SwiftUI

struct VGTabBar: View {
    @Binding var selection: AppTab
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func item(for tab: AppTab) -> (label: String, icon: String) {
        switch tab {
        case .home:      return ("Home", "house")
        case .goals:     return ("Goals", "circle.circle")
        case .explore:   return ("Explore", "magnifyingglass")
        case .community: return ("Community", "person.2")
        case .profile:   return ("Profile", "person")
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.visibleTabs, id: \.self) { tab in
                tabItem(tab: tab, label: item(for: tab).label, icon: item(for: tab).icon)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 4)
        .background(
            colorScheme == .dark
                ? Color(red: 0.086, green: 0.067, blue: 0.047).opacity(0.92)
                : VGTheme.warmWhite
        )
        .overlay(alignment: .top) {
            Rectangle().frame(height: 0.5).foregroundStyle(VGTheme.separator)
        }
        .background(.ultraThinMaterial)
    }

    private func tabItem(tab: AppTab, label: String, icon: String) -> some View {
        let isActive = selection == tab
        return Button {
            if reduceMotion {
                selection = tab
            } else {
                withAnimation(.easeInOut(duration: 0.15)) { selection = tab }
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            VStack(spacing: 4) {
                Rectangle()
                    .frame(height: 2)
                    .foregroundStyle(isActive ? VGTheme.accentTerra : .clear)
                    .shadow(color: isActive ? VGTheme.accentTerra : .clear, radius: 5)

                Image(systemName: icon)
                    .symbolVariant(isActive ? .fill : .none)
                    .font(.system(size: 22))
                    .foregroundStyle(isActive ? VGTheme.accentTerra : VGTheme.textMuted)
                    .shadow(color: isActive && colorScheme == .dark
                            ? VGTheme.accentTerra.opacity(0.55) : .clear, radius: 6)

                Text(label)
                    .font(.caption2.weight(isActive ? .semibold : .regular))
                    .kerning(0.4)
                    .foregroundStyle(isActive ? VGTheme.accentTerra : VGTheme.textMuted)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.top, 6)
            .padding(.bottom, 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}
