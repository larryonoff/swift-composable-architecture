@testable import ComposableArchitecture
import SwiftUI
import XCTest

@available(iOS 17, macOS 14, tvOS 17, watchOS 10, *)
final class TextFieldAlertTests: BaseTCATestCase {
  @MainActor
  func testSubmit() throws {
    @SwiftUI.Bindable var store = Store(initialState: Rename.State()) { Rename() }
    store.send(.rename)
    let alert = try XCTUnwrap(store.alert)
    XCTAssertEqual(alert.textField.initialText, "Blob")
    let scoped = try XCTUnwrap($store.scope(\.$alert, action: \.alert).wrappedValue)
    scoped.send(try XCTUnwrap(alert.submitButton(with: "Blob Jr.").action.action))
    XCTAssertEqual(store.name, "Blob Jr.")
    XCTAssertNil(store.alert)
    store.send(.rename)
    XCTAssertEqual(store.alert?.textField.initialText, "Blob Jr.")
    XCTAssertNotEqual(store.alert?.id, alert.id)
  }

  @MainActor
  func testCancel() {
    @SwiftUI.Bindable var store = Store(initialState: Rename.State()) { Rename() }
    store.send(.rename)
    $store.scope(\.$alert, action: \.alert).wrappedValue = nil
    XCTAssertEqual(store.name, "Blob")
    XCTAssertNil(store.alert)
  }

  #if os(iOS) || os(macOS) || os(visionOS)
    @MainActor
    func testDismissalOfPreviousAlert() throws {
      @SwiftUI.Bindable var store = Store(initialState: Rename.State()) { Rename() }
      store.send(.rename)
      let item = $store.scope(\.$alert, action: \.alert)
      let firstID = try XCTUnwrap(store.alert?.id)
      let first = item[alertID: firstID]
      store.send(.rename)
      let secondID = try XCTUnwrap(store.alert?.id)
      XCTAssertNotEqual(firstID, secondID)
      first.wrappedValue = nil
      XCTAssertEqual(store.alert?.id, secondID)
      let second = $store.scope(\.$alert, action: \.alert)
      second[alertID: secondID].wrappedValue = nil
      XCTAssertNil(store.alert)
    }
  #endif

  @MainActor
  func testDestination() throws {
    @SwiftUI.Bindable var store = Store(
      initialState: Rename.State(destination: .rename(.rename("Blob")))
    ) {
      Rename()
    }
    let scoped = try XCTUnwrap(
      $store.scope(\.$destination, action: \.destination).rename.wrappedValue
    )
    scoped.send(.save(""))
    XCTAssertEqual(store.name, "")
    XCTAssertNil(store.destination)
  }
}

@Reducer private struct Rename {
  @Reducer enum Destination {
    @ReducerCaseIgnored case rename(TextFieldAlertState<RenameAction>)

    @CasePathable
    enum Action {
      case rename(RenameAction)
    }
  }

  @ObservableState
  struct State {
    @Presents var alert: TextFieldAlertState<RenameAction>?
    @Presents var destination: Destination.State?
    var name = "Blob"
  }

  enum Action {
    case alert(PresentationAction<RenameAction>)
    case destination(PresentationAction<Destination.Action>)
    case rename
  }

  @CasePathable
  enum RenameAction {
    case save(String)
  }

  var body: some ReducerOf<Self> {
    Reduce({ state, action in
      switch action {
      case let .alert(.presented(.save(name))),
        let .destination(.presented(.rename(.save(name)))):
        state.name = name
        return .none
      case .alert, .destination:
        return .none
      case .rename:
        state.alert = .rename(state.name)
        return .none
      }
    })
    .ifLet(\.$alert, action: \.alert)
    .ifLet(\.$destination, action: \.destination)
  }
}

extension TextFieldAlertState where Action == Rename.RenameAction {
  fileprivate static func rename(_ name: String) -> Self {
    Self {
      TextState("Rename")
    } actions: {
      TextFieldState(text: name) { TextState("Name") }
      ButtonState(action: \.save) { TextState("Save") }
      ButtonState(role: .cancel) { TextState("Cancel") }
    }
  }
}

#if os(iOS) || os(macOS) || os(visionOS)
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
