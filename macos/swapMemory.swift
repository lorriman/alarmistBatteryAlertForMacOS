import Darwin // For sysctlbyname, errno, and strerror
import FlutterMacOS

// Enum to specify the unit for the string representation
enum SwapUnit {
    case megabytes
    case gigabytes
}

// Function to get swap usage with unit-specific string output
func getSwapUsed(unit: SwapUnit) -> Result<(bytes: UInt64, formattedString: String), Error> {
    // Define the structure to hold swap usage data
    var swapInfo = xsw_usage()
    var size = MemoryLayout<xsw_usage>.size

    // Call sysctlbyname with "vm.swapusage"
    let result = sysctlbyname("vm.swapusage", &swapInfo, &size, nil, 0)

    // Check for success
    if result == 0 {
        // Success: calculate the swap used in bytes
        let swapUsedBytes = swapInfo.xsu_used

        // Convert to the requested unit and format as a string
        let formattedString: String
        switch unit {
        case .megabytes:
            let swapUsedMB = Double(swapUsedBytes) / (1024 * 1024)
            formattedString = String(format: "%.2f MB", swapUsedMB)
        case .gigabytes:
            let swapUsedGB = Double(swapUsedBytes) / (1024 * 1024 * 1024)
            formattedString = String(format: "%.2f GB", swapUsedGB)
        }

        // Return both the raw bytes and the formatted string
        return .success((bytes: swapUsedBytes, formattedString: formattedString))
    } else {
        // Failure: get the error code and message
        let errorCode = errno
        let errorMessage = String(cString: strerror(errorCode))
        let error = NSError(domain: "sysctl",
                            code: Int(errorCode),
                            userInfo: [NSLocalizedDescriptionKey: "Failed to get swap usage: \(errorMessage)"])
        logToFile("Failed to get swap usage: \(errorMessage)")
        return .failure(error)
    }
}

// Example usage with different units
func printSwapUsage() {
    // Test with megabytes
    switch getSwapUsed(unit: .megabytes) {
    case .success(let (bytes, formattedString)):
        print("Swap Used (MB): \(bytes) bytes, \(formattedString)")
    case let .failure(error):
        print(error.localizedDescription)
    }

    // Test with gigabytes
    switch getSwapUsed(unit: .gigabytes) {
    case .success(let (bytes, formattedString)):
        print("Swap Used (GB): \(bytes) bytes, \(formattedString)")
    case let .failure(error):
        print(error.localizedDescription)
    }
}

// Example usage with different units
func getSwapUsageInMegabytesAsString() -> String {
    // Test with megabytes
    switch getSwapUsed(unit: .megabytes) {
    case .success(let (bytes, formattedString)):
        return formattedString
    case let .failure(error):
        return error.localizedDescription
    }
}

// Function to fetch swap usage
func flutterFetchSwapUsage(unit: SwapUnit) -> [String: Any] {
    // Define the structure to hold swap usage data
    var swapInfo = xsw_usage()
    var size = MemoryLayout<xsw_usage>.size

    // Call sysctlbyname with "vm.swapusage"
    let result = sysctlbyname("vm.swapusage", &swapInfo, &size, nil, 0)

    // Prepare the response dictionary
    var response: [String: Any] = [
        "error": "",
        "amount": 0,
        "formattedString": "",
    ]

    // Check for success or failure
    if result == 0 {
        // Success: get the swap usage in bytes
        let swapUsedBytes = swapInfo.xsu_used

        // Convert to Dart-compatible Int (assuming no overflow beyond 2^63-1)
        let swapUsedInt = Int(swapUsedBytes) // Safe if < 9 EB

        // Format the string based on the unit
        let formattedString: String
        switch unit {
        case .megabytes:
            let swapUsedMB = Double(swapUsedBytes) / (1024 * 1024)
            formattedString = String(format: "%.2f MB", swapUsedMB)
        case .gigabytes:
            let swapUsedGB = Double(swapUsedBytes) / (1024 * 1024 * 1024)
            formattedString = String(format: "%.2f GB", swapUsedGB)
        }

        // Populate the response
        response["amount"] = swapUsedInt
        response["formattedString"] = formattedString
    } else {
        // Failure: get the error message
        let errorCode = errno
        let errorMessage = String(cString: strerror(errorCode))
        response["error"] = "Failed to get swap usage: \(errorMessage)"
        logToFile("Failed to get swap usage: \(errorMessage)")
    }

    return response
}
