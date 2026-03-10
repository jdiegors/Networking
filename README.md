# 🌐 Networking

A lightweight, project-agnostic Swift networking package with **runtime-togglable debug logging**. Drop it into any iOS, macOS, tvOS, or watchOS project and start making API calls immediately.

## Features

- ✅ Async/await API built on `URLSession`
- 🔍 Runtime debug logging — toggle on/off without recompiling
- 📋 Two log levels: `.minimal` (request/status) and `.verbose` (headers + body)
- 🧩 Protocol-based design for easy mocking and testability
- 🔌 Injectable `URLSession` for unit testing
- 📦 Zero external dependencies

## Requirements

| Platform | Minimum |
|----------|---------|
| iOS      | 15.0    |
| macOS    | 12.0    |
| tvOS     | 15.0    |
| watchOS  | 8.0     |
| Swift    | 5.9+    |

## Installation

### Swift Package Manager

Add the package in Xcode:

1. **File → Add Package Dependencies**
2. Enter the repository URL or select **Add Local…** and point to the `Networking` folder
3. Add `Networking` to your target

Or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://your-repo-url/Networking.git", from: "1.0.0")
]
```

## Quick Start

```swift
import Networking

// Enable debug logging (optional)
NetworkLogger.shared.isEnabled.value = true

// Make a request
let client = NetworkClient()
let data = try await client.request(from: PostsAPI.list)
```

---

## Full Example

Below is a complete, working example showing how to define an API, configure the networking layer, and make requests in a SwiftUI app.

### 1. Define Your API Configuration

```swift
import Networking

enum AppConfig {
    static let network = NetworkConfiguration(
        baseURL: "https://jsonplaceholder.typicode.com",
        defaultHeaders: [
            "Accept": "application/json",
            "Content-Type": "application/json"
        ],
        timeoutInterval: 30
    )
}
```

### 2. Define Your API Endpoints

```swift
import Foundation
import Networking

enum PostsAPI: APIBuilder {
    case list
    case detail(id: Int)
    case create(title: String, body: String, userId: Int)
    case delete(id: Int)

    // MARK: - APIBuilder

    var url: URL {
        switch self {
        case .list:
            return URL(string: AppConfig.network.buildURL(path: "posts"))!
        case .detail(let id):
            return URL(string: AppConfig.network.buildURL(path: "posts/\(id)"))!
        case .create:
            return URL(string: AppConfig.network.buildURL(path: "posts"))!
        case .delete(let id):
            return URL(string: AppConfig.network.buildURL(path: "posts/\(id)"))!
        }
    }

    var method: HttpMethod {
        switch self {
        case .list, .detail: return .GET
        case .create:        return .POST
        case .delete:        return .DELETE
        }
    }

    var body: Data? {
        switch self {
        case .create(let title, let body, let userId):
            return try? JSONEncoder().encode([
                "title": title,
                "body": body,
                "userId": "\(userId)"
            ])
        default:
            return nil
        }
    }

    var headers: [String: String]? {
        AppConfig.network.defaultHeaders
    }

    var urlRequest: URLRequest? {
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        request.timeoutInterval = AppConfig.network.timeoutInterval
        headers?.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        return request
    }
}
```

### 3. Create a Service Layer

```swift
import Foundation
import Networking

struct Post: Codable, Identifiable {
    let id: Int
    let userId: Int
    let title: String
    let body: String
}

class PostsService {
    private let client: NetworkProvider

    init(client: NetworkProvider = NetworkClient()) {
        self.client = client
    }

    func fetchAll() async throws -> [Post] {
        let data = try await client.request(from: PostsAPI.list)
        return try JSONDecoder().decode([Post].self, from: data)
    }

    func fetch(id: Int) async throws -> Post {
        let data = try await client.request(from: PostsAPI.detail(id: id))
        return try JSONDecoder().decode(Post.self, from: data)
    }

    func create(title: String, body: String, userId: Int) async throws -> Post {
        let data = try await client.request(from: PostsAPI.create(
            title: title, body: body, userId: userId
        ))
        return try JSONDecoder().decode(Post.self, from: data)
    }

    func delete(id: Int) async throws {
        _ = try await client.request(from: PostsAPI.delete(id: id))
    }
}
```

### 4. Use in SwiftUI

```swift
import SwiftUI
import Networking

struct ContentView: View {
    @State private var posts: [Post] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let service = PostsService()

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading…")
                } else if let error = errorMessage {
                    Text(error).foregroundStyle(.red)
                } else {
                    List(posts) { post in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(post.title).font(.headline)
                            Text(post.body).font(.caption).lineLimit(2)
                        }
                    }
                }
            }
            .navigationTitle("Posts")
            .task { await loadPosts() }
        }
    }

    private func loadPosts() async {
        isLoading = true
        defer { isLoading = false }

        do {
            posts = try await service.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
```

### 5. Enable Debug Logging

Toggle logging anywhere — typically in your `App` init or a debug settings screen:

```swift
import Networking

@main
struct MyApp: App {
    init() {
        #if DEBUG
        NetworkLogger.shared.isEnabled.value = true
        NetworkLogger.shared.logLevel.value = .verbose
        #endif
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

Console output when logging is enabled:

```
🚀 REQUEST [GET]: https://jsonplaceholder.typicode.com/posts
✅ RESPONSE [200]: https://jsonplaceholder.typicode.com/posts
📄 DATA: [{"userId":1,"id":1,"title":"sunt aut facere...
```

## Error Handling

The package maps HTTP status codes to typed `ApiError` cases:

| Status Code | Error Case            |
|-------------|-----------------------|
| 400         | `.badRequest`         |
| 401         | `.unauthorized`       |
| 403         | `.forbidden`          |
| 404         | `.notFound`           |
| 500         | `.internalServerError`|
| 502         | `.badGateway`         |
| 503         | `.serviceUnavailable` |
| 504         | `.gatewayTimeOut`     |
| Other       | `.unidentified(data:)`|

```swift
do {
    let posts = try await service.fetchAll()
} catch ApiError.unauthorized {
    // Handle 401 — e.g. redirect to login
} catch ApiError.notFound {
    // Handle 404
} catch {
    // Handle other errors
}
```

## Testing

Run the included test suite:

```bash
swift test
```

Mock the networking layer in your own tests by conforming to `NetworkProvider`:

```swift
class MockNetworkClient: NetworkProvider {
    var mockData: Data = Data()
    var mockError: Error?

    func request(from endPoint: APIBuilder) async throws -> Data {
        if let error = mockError { throw error }
        return mockData
    }
}

// Usage in tests
let mock = MockNetworkClient()
mock.mockData = try JSONEncoder().encode([Post(id: 1, userId: 1, title: "Test", body: "Body")])
let service = PostsService(client: mock)
let posts = try await service.fetchAll()
```

## License

MIT
