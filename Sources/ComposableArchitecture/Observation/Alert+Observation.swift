import SwiftUI

extension View {
  #if os(iOS) || os(macOS) || os(visionOS)
    /// Presents an alert that sends a single action with the submitted text.
    ///
    /// ```swift
    /// .alert($store.scope(\.$alert, action: \.alert))
    /// ```
    @preconcurrency @MainActor
    public func alert<Action>(
      _ item: Binding<Store<TextFieldAlertState<Action>, Action>?>
    ) -> some View {
      let store = item.wrappedValue
      return alert(item[alertID: store?.currentState.id]) { action in
        if let action { store?.send(action) }
      }
    }
  #endif

  /// Presents an alert when a piece of optional state held in a store becomes non-`nil`.
  @preconcurrency @MainActor
  public func alert<Action>(_ item: Binding<Store<AlertState<Action>, Action>?>) -> some View {
    let store = item.wrappedValue
    let alertState = store?._withState { $0 }
    return self.alert(
      (alertState?.title).map(Text.init) ?? Text(verbatim: ""),
      isPresented: Binding(item),
      presenting: alertState,
      actions: { alertState in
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

#if os(iOS) || os(macOS) || os(visionOS)
  extension Optional {
    @MainActor
    subscript<Action>(
      alertID id: UUID?
    ) -> TextFieldAlertState<Action>?
    where Wrapped == Store<TextFieldAlertState<Action>, Action> {
      get { self?.currentState }
      set {
        // A button can synchronously present another alert before SwiftUI dismisses this one.
        if newValue == nil, let id, self?.currentState.id == id {
          self = nil
        }
      }
    }
  }
#endif
