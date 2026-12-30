#if os(iOS) || os(macOS) || os(visionOS)
  import ComposableArchitecture
  import SwiftUI
  import XCTest

  @available(iOS 17, macOS 14, *)
  final class TextFieldAlertTests: BaseTCATestCase {
    @MainActor
    func testSubmit() async throws {
      let store = TestStore(initialState: Rename.State()) { Rename() }
      await store.send(.rename) {
        $0.alert = .rename("Blob")
      }
      let field = try XCTUnwrap(store.state.alert?.textField)
      field.text = "Blob Jr."
      XCTAssertEqual(store.state.name, "Blob")
      await store.send(.alert(.presented(.save))) {
        $0.name = "Blob Jr."
        $0.alert = nil
      }
    }

    @MainActor
    func testCancelAndReopen() throws {
      @SwiftUI.Bindable var store = Store(initialState: Rename.State()) { Rename() }
      store.send(.rename)
      let oldField = try XCTUnwrap(store.alert?.textField)
      oldField.text = "Discard"
      let first = $store.scope(\.$alert, action: \.alert)
      first.wrappedValue = nil
      XCTAssertNil(store.alert)
      XCTAssertEqual(store.name, "Blob")

      store.send(.rename)
      oldField.text = "Late edit"
      XCTAssertEqual(store.alert?.textField?.text, "Blob")
      let second = try XCTUnwrap($store.scope(\.$alert, action: \.alert).wrappedValue)
      store.alert?.textField?.text = ""
      second.send(.save)
      XCTAssertEqual(store.name, "")
      XCTAssertNil(store.alert)
    }

    @MainActor
    func testDestination() throws {
      @SwiftUI.Bindable var store = Store(
        initialState: Rename.State(destination: .rename(.rename("Blob")))
      ) {
        Rename()
      }
      let binding: Binding<Store<AlertState<Rename.Alert>, Rename.Alert>?> =
        $store.scope(\.$destination, action: \.destination).rename
      let child = try XCTUnwrap(binding.wrappedValue)
      let field = try XCTUnwrap(store.destination?.rename?.textField)
      field.text = "Blob Jr."
      child.send(.save)
      XCTAssertEqual(store.name, "Blob Jr.")
      XCTAssertNil(store.destination)
    }
  }

  @Reducer private struct Rename {
    @Reducer enum Destination {
      @ReducerCaseIgnored case rename(AlertState<Alert>)

      @CasePathable
      enum Action {
        case rename(Alert)
      }
    }

    @ObservableState
    struct State: Equatable {
      @Presents var alert: AlertState<Alert>?
      @Presents var destination: Destination.State?
      var name = "Blob"
    }

    enum Action {
      case alert(PresentationAction<Alert>)
      case destination(PresentationAction<Destination.Action>)
      case rename
    }

    enum Alert { case save }

    var body: some ReducerOf<Self> {
      Reduce { state, action in
        switch action {
        case .alert(.presented(.save)):
          if let name = state.alert?.textField?.text { state.name = name }
        case .destination(.presented(.rename(.save))):
          if let name = state.destination?.rename?.textField?.text { state.name = name }
        case .alert, .destination:
          break
        case .rename:
          state.alert = .rename(state.name)
        }
        return .none
      }
      .ifLet(\.$alert, action: \.alert)
      .ifLet(\.$destination, action: \.destination)
    }
  }

  extension Rename.Destination.State: Equatable {}

  extension AlertState where Action == Rename.Alert {
    fileprivate static func rename(_ name: String) -> Self {
      Self {
        TextState("Rename")
      } actions: {
        TextFieldState(text: name) { TextState("Name") }
        ButtonState(action: .save) { TextState("Save") }
        ButtonState(role: .cancel) { TextState("Cancel") }
      }
    }
  }

  @available(iOS 17, macOS 14, *)
  private struct RenameView: View {
    @SwiftUI.Bindable var store: StoreOf<Rename>

    var body: some View {
      Button(store.name) { store.send(.rename) }
        .alert($store.scope(\.$alert, action: \.alert))
        .alert($store.scope(\.$destination, action: \.destination).rename)
    }
  }
#endif
