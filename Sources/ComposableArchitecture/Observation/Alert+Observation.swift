import SwiftUI

extension View {
  /// Presents an alert when a piece of optional state held in a store becomes non-`nil`.
  @preconcurrency @MainActor
  public func alert<Action>(_ item: Binding<Store<AlertState<Action>, Action>?>) -> some View {
    alert(item) { EmptyView() }
  }

  /// Presents an alert with additional controls before its buttons.
  ///
  /// Bind text fields to the parent feature so editing does not dismiss the alert.
  ///
  /// ```swift
  /// .alert($store.scope(\.alert, action: \.alert)) {
  ///   TextField("Name", text: $store.draft.sending(\.draftChanged))
  /// }
  /// ```
  @preconcurrency @MainActor
  public func alert<ButtonAction, Actions: View>(
    _ item: Binding<Store<AlertState<ButtonAction>, ButtonAction>?>,
    @ViewBuilder actions: () -> Actions
  ) -> some View {
    let store = item.wrappedValue
    let alertState = store?._withState { $0 }
    return self.alert(
      (alertState?.title).map(Text.init) ?? Text(verbatim: ""),
      isPresented: Binding(item),
      presenting: alertState,
      actions: { alertState in
        actions()
        ForEach(alertState.buttons) { button in
          Button(role: button.role.map(ButtonRole.init)) {
            switch button.action.type {
            case .send(let action):
              if let action {
                store?.send(action)
              }
            case .animatedSend(let action, let animation):
              if let action {
                withAnimation(animation) {
                  _ = store?.send(action)
                }
              }
            @unknown default:
              break
            }
          } label: {
            Text(button.label)
          }
        }
      },
      message: {
        $0.message.map(Text.init)
      }
    )
  }

  /// Presents an alert when a piece of optional state held in a store becomes non-`nil`.
  @preconcurrency @MainActor
  public func confirmationDialog<Action>(
    _ item: Binding<Store<ConfirmationDialogState<Action>, Action>?>
  ) -> some View {
    let store = item.wrappedValue
    let confirmationDialogState = store?._withState { $0 }
    return self.confirmationDialog(
      (confirmationDialogState?.title).map(Text.init) ?? Text(verbatim: ""),
      isPresented: Binding(item),
      titleVisibility: (confirmationDialogState?.titleVisibility).map(Visibility.init)
        ?? .automatic,
      presenting: confirmationDialogState,
      actions: { confirmationDialogState in
        ForEach(confirmationDialogState.buttons) { button in
          Button(role: button.role.map(ButtonRole.init)) {
            switch button.action.type {
            case .send(let action):
              if let action {
                store?.send(action)
              }
            case .animatedSend(let action, let animation):
              if let action {
                withAnimation(animation) {
                  _ = store?.send(action)
                }
              }
            @unknown default:
              break
            }
          } label: {
            Text(button.label)
          }
        }
      },
      message: {
        $0.message.map(Text.init)
      }
    )
  }
}
