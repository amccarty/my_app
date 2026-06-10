import Foundation
import Darwin
import IOKit

// MARK: - System Resource Monitor

/// Provides CPU and GPU utilisation percentages using macOS system APIs.
///
/// - CPU usage is calculated from Mach host_statistics ticks delta between samples.
/// - GPU usage is read from the IOAccelerator entry in the IOKit registry.
final class SystemMonitor {

    // Stored across calls to compute delta
    private var prevUser:   UInt64 = 0
    private var prevSystem: UInt64 = 0
    private var prevIdle:   UInt64 = 0
    private var prevNice:   UInt64 = 0

    // MARK: CPU

    /// Returns the combined CPU utilisation across all cores as a value 0–100,
    /// or `nil` if the Mach call fails.
    func cpuUsage() -> Double? {
        var loadInfo = host_cpu_load_info_data_t()
        var count    = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride
        )

        let kr = withUnsafeMutablePointer(to: &loadInfo) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return nil }

        let user   = UInt64(loadInfo.cpu_ticks.0)   // CPU_STATE_USER
        let system = UInt64(loadInfo.cpu_ticks.1)   // CPU_STATE_SYSTEM
        let idle   = UInt64(loadInfo.cpu_ticks.2)   // CPU_STATE_IDLE
        let nice   = UInt64(loadInfo.cpu_ticks.3)   // CPU_STATE_NICE

        let deltaUser   = user   - prevUser
        let deltaSystem = system - prevSystem
        let deltaIdle   = idle   - prevIdle
        let deltaNice   = nice   - prevNice

        prevUser   = user
        prevSystem = system
        prevIdle   = idle
        prevNice   = nice

        let total = deltaUser + deltaSystem + deltaIdle + deltaNice
        guard total > 0 else { return nil }

        let used = deltaUser + deltaSystem + deltaNice
        return min(100.0, max(0.0, Double(used) / Double(total) * 100.0))
    }

    // MARK: GPU

    /// Returns GPU device utilisation (averaged over all accelerators) as a
    /// value 0–100, or `nil` if IOKit can't provide the information.
    func gpuUsage() -> Double? {
        var iterator: io_iterator_t = 0
        let matching = IOServiceMatching("IOAccelerator")
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }

        var totalUsage: Double = 0
        var gpuCount = 0

        var service: io_service_t = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }

            var propsRef: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                  let properties = propsRef?.takeRetainedValue() as? [String: Any],
                  let perfStats  = properties["PerformanceStatistics"] as? [String: Any]
            else { continue }

            // The key name varies slightly across GPU vendors/drivers
            let utilisation: Double? = {
                if let v = perfStats["Device Utilization %"] as? Double  { return v }
                if let v = perfStats["Device Utilization %"] as? Int     { return Double(v) }
                if let v = perfStats["GPU Activity(%)"]     as? Double   { return v }
                if let v = perfStats["GPU Activity(%)"]     as? Int      { return Double(v) }
                return nil
            }()

            if let u = utilisation {
                totalUsage += u
                gpuCount   += 1
            }
        }

        return gpuCount > 0 ? totalUsage / Double(gpuCount) : nil
    }
}
