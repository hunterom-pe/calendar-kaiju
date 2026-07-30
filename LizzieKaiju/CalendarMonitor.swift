import Foundation
import EventKit

/// Monitors Apple Calendar events using EKEventStore, polling every 60s
/// for events starting within the user-configured lead time (2m, 5m, 10m).
final class CalendarMonitor {
    static let shared = CalendarMonitor()
    
    /// User-configurable lead time in minutes (defaults to 5 minutes)
    var leadTimeMinutes: Int {
        get {
            let val = UserDefaults.standard.integer(forKey: "LizzieLeadTimeMinutes")
            return val > 0 ? val : 5
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "LizzieLeadTimeMinutes")
            checkUpcomingMeetings()
        }
    }
    
    /// Callback triggered when an upcoming event is detected.
    /// Passes (formattedStartTime, eventTitle)
    var onUpcomingMeetingDetected: ((_ startTimeString: String, _ title: String) -> Void)?
    
    private let eventStore = EKEventStore()
    private var timer: Timer?
    private var triggeredEventIDs = Set<String>()
    
    private init() {}
    
    /// Request calendar access and start polling if granted.
    func startMonitoring() {
        requestCalendarAccess { [weak self] granted in
            guard let self = self, granted else {
                print("[Lizzie] Calendar access was not granted.")
                return
            }
            
            print("[Lizzie] Calendar access granted. Starting polling engine.")
            DispatchQueue.main.async {
                self.checkUpcomingMeetings()
                self.timer?.invalidate()
                self.timer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
                    self?.checkUpcomingMeetings()
                }
            }
        }
    }
    
    private func requestCalendarAccess(completion: @escaping (Bool) -> Void) {
        if #available(macOS 14.0, *) {
            eventStore.requestFullAccessToEvents { granted, error in
                if let error = error {
                    print("[Lizzie] Error requesting calendar access: \(error.localizedDescription)")
                }
                completion(granted)
            }
        } else {
            eventStore.requestAccess(to: .event) { granted, error in
                if let error = error {
                    print("[Lizzie] Error requesting calendar access: \(error.localizedDescription)")
                }
                completion(granted)
            }
        }
    }
    
    /// Queries EKEventStore for events starting in the range [now, now + leadTimeMinutes]
    func checkUpcomingMeetings() {
        let status = EKEventStore.authorizationStatus(for: .event)
        var isAuthorized = (status == .authorized)
        if #available(macOS 14.0, *) {
            if status == .fullAccess {
                isAuthorized = true
            }
        }
        guard isAuthorized else { return }
        
        let now = Date()
        let leadTimeInterval = TimeInterval(leadTimeMinutes * 60)
        let searchEndDate = now.addingTimeInterval(leadTimeInterval)
        
        // Predicate for events starting between now and searchEndDate
        let predicate = eventStore.predicateForEvents(withStart: now, end: searchEndDate, calendars: nil)
        let events = eventStore.events(matching: predicate)
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeStyle = .short
        dateFormatter.dateStyle = .none
        
        for event in events {
            // Ignore all-day events unless desired, or filter by active events
            guard !event.isAllDay else { continue }
            
            // Unique identifier per event occurrence
            let eventKey = "\(event.eventIdentifier ?? "")_\(event.startDate.timeIntervalSince1970)"
            
            if !triggeredEventIDs.contains(eventKey) {
                triggeredEventIDs.insert(eventKey)
                
                let startTimeString = dateFormatter.string(from: event.startDate)
                let title = event.title ?? "Meeting"
                
                print("[Lizzie] Calendar alert triggered for meeting: '\(title)' at \(startTimeString)")
                
                DispatchQueue.main.async { [weak self] in
                    self?.onUpcomingMeetingDetected?(startTimeString, title)
                }
                break // Trigger one stomp per polling cycle
            }
        }
    }
    
    /// Manually trigger a test meeting stomp for demonstration
    func triggerTestMeetingAlert() {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        let testTime = formatter.string(from: Date().addingTimeInterval(TimeInterval(leadTimeMinutes * 60)))
        onUpcomingMeetingDetected?(testTime, "Design Review")
    }
}
