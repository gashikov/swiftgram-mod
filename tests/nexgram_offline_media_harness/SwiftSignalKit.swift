import Foundation
public enum NoError: Error {}
public protocol Disposable { func dispose() }
public struct EmptyDisposableType: Disposable { public func dispose() {} }
public let EmptyDisposable: Disposable = EmptyDisposableType()
public final class ActionDisposable: Disposable {
    private let action: () -> Void
    public init(_ action: @escaping () -> Void) { self.action = action }
    public func dispose() { action() }
}
public final class MetaDisposable: Disposable {
    public init() {}
    public func set(_ value: Disposable?) {}
    public func dispose() {}
}
public final class Subscriber<T, E: Error> {
    let next: (T) -> Void
    let completed: () -> Void
    let error: (E) -> Void
    init(next: @escaping (T) -> Void, error: @escaping (E) -> Void, completed: @escaping () -> Void) { self.next = next; self.error = error; self.completed = completed }
    public func putNext(_ value: T) { next(value) }
    public func putError(_ value: E) { error(value) }
    public func putCompletion() { completed() }
}
public final class Signal<T, E: Error> {
    private let generator: (Subscriber<T,E>) -> Disposable
    public init(_ generator: @escaping (Subscriber<T,E>) -> Disposable) { self.generator = generator }
    public func start(next: @escaping (T) -> Void = { _ in }, error: @escaping (E) -> Void = { _ in }, completed: @escaping () -> Void = {}) -> Disposable {
        return generator(Subscriber(next: next, error: error, completed: completed))
    }
    public func startStandalone(next: @escaping (T) -> Void = { _ in }) -> Disposable { return start(next: next) }
    public static func single(_ value: T) -> Signal<T,E> { return Signal { subscriber in subscriber.putNext(value); subscriber.putCompletion(); return EmptyDisposable } }
    public static func fail(_ error: E) -> Signal<T,E> { return Signal { subscriber in subscriber.putError(error); return EmptyDisposable } }
    public static func complete() -> Signal<T,E> { return Signal { subscriber in subscriber.putCompletion(); return EmptyDisposable } }
}
precedencegroup PipeRight { associativity: left higherThan: DefaultPrecedence }
infix operator |> : PipeRight
public func |> <T, U>(value: T, function: (T) -> U) -> U { function(value) }
public func map<A,B,E>(_ f: @escaping (A) -> B) -> (Signal<A,E>) -> Signal<B,E> { { source in Signal<B,E> { out in source.start(next: { out.putNext(f($0)) }, error: { out.putError($0) }, completed: { out.putCompletion() }) } } }
public func mapToSignal<A,B,E>(_ f: @escaping (A) -> Signal<B,E>) -> (Signal<A,E>) -> Signal<B,E> { { source in Signal<B,E> { out in source.start(next: { value in let _ = f(value).start(next: { out.putNext($0) }, completed: { out.putCompletion() }) }) } } }
public func `catch`<T,E,F>(_ f: @escaping (E) -> Signal<T,F>) -> (Signal<T,E>) -> Signal<T,F> { { source in Signal<T,F> { out in source.start(next: { out.putNext($0) }, error: { error in let _ = f(error).start(next: { out.putNext($0) }, error: { out.putError($0) }, completed: { out.putCompletion() }) }, completed: { out.putCompletion() }) } } }
public func distinctUntilChanged<T: Equatable, E>(_ signal: Signal<T,E>) -> Signal<T,E> { signal }
public func ignoreValues<T,E>(_ source: Signal<T,E>) -> Signal<Never,E> { Signal<Never,E> { out in source.start(completed: { out.putCompletion() }) } }
public final class Queue { public static func mainQueue() -> Queue { Queue() } }
public func then<T,E>(_ next: Signal<T,E>) -> (Signal<T,E>) -> Signal<T,E> { { source in Signal<T,E> { out in source.start(next: { out.putNext($0) }, error: { out.putError($0) }, completed: { let _ = next.start(next: { out.putNext($0) }, error: { out.putError($0) }, completed: { out.putCompletion() }) }) } } }
public func timeout<T,E>(_ seconds: Double, queue: Queue, alternate: Signal<T,E>) -> (Signal<T,E>) -> Signal<T,E> { { $0 } }
public func combineLatest<T,E>(_ signals: [Signal<T,E>]) -> Signal<[T],E> { Signal<[T],E> { out in
    var values = [T?](repeating: nil, count: signals.count)
    for (index, signal) in signals.enumerated() { let _ = signal.start(next: { value in values[index] = value }, error: { out.putError($0) }) }
    if values.allSatisfy({ $0 != nil }) { out.putNext(values.map { $0! }); out.putCompletion() }
    return EmptyDisposable
} }
