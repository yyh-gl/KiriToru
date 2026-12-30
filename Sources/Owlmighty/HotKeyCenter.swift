import Carbon.HIToolbox
import Foundation

/// Global hot keys through Carbon's RegisterEventHotKey, which needs no accessibility permission.
final class HotKeyCenter {
    static let shared = HotKeyCenter()

    private var handlers: [UInt32: () -> Void] = [:]
    private var references: [EventHotKeyRef] = []
    private var nextID: UInt32 = 1
    private var handlerInstalled = false

    /// Returns false when another application already owns the combination.
    @discardableResult
    func register(keyCode: Int, modifiers: Int, handler: @escaping () -> Void) -> Bool {
        installHandlerIfNeeded()
        var reference: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x5348_4B54), id: nextID)
        let status = RegisterEventHotKey(
            UInt32(keyCode), UInt32(modifiers), id, GetApplicationEventTarget(), 0, &reference)
        guard status == noErr, let reference else { return false }
        handlers[nextID] = handler
        references.append(reference)
        nextID += 1
        return true
    }

    private func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ in
                var id = EventHotKeyID()
                let status = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
                if status == noErr {
                    HotKeyCenter.shared.handlers[id.id]?()
                }
                return noErr
            },
            1, &spec, nil, nil)
    }
}
