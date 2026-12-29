import Foundation
import FoundationModels
import LedgelingsCore

/// The models that may name a snippet suggestion: Apple's on this Mac, or LM Studio's on this Mac.
///
/// Nothing here can reach the internet, whatever the settings say. Apple's is
/// `SystemLanguageModel`, the one on the Mac (never `PrivateCloudComputeLanguageModel`, which
/// is Apple's servers). LM Studio is asked only at an address of this computer, over a session
/// that uses no proxy and follows no redirect, and not while LM Studio is linked to another
/// machine that could answer in its place. `SnippetSuggesterTests` holds all of it to that.
struct LocalNamer: Sendable {
    let model: SnippetSuggest.Model
    /// Puts one question to it; throws `SnippetSuggest.NoModel` when there is nobody to ask.
    let ask: @Sendable (SnippetSuggest.Question) async throws -> String

    // MARK: Apple's

    static func apple() -> Result<LocalNamer, SnippetSuggest.NoModel> {
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available: break
        case .unavailable(.deviceNotEligible): return .failure(.init(tr("this Mac has no Apple Intelligence")))
        case .unavailable(.appleIntelligenceNotEnabled): return .failure(.init(tr("Apple Intelligence is off in System Settings")))
        case .unavailable(.modelNotReady): return .failure(.init(tr("Apple's model is still downloading")))
        case .unavailable: return .failure(.init(tr("Apple's model is not available")))
        }
        return .success(LocalNamer(model: .apple) { question in
            // A session of its own for each text: one that saw the others mixes them up.
            let session = LanguageModelSession(model: model, instructions: question.system)
            let options = GenerationOptions(temperature: 0, maximumResponseTokens: question.maxTokens)
            return try await session.respond(to: question.user, options: options).content
        })
    }

    // MARK: LM Studio's

    /// A request to LM Studio, and its reply. The tests hand in their own.
    typealias Fetch = @Sendable (URLRequest) async throws -> Data

    /// LM Studio with `name` installed, or why not. `linked` says whether it may pass a question to another machine.
    static func lmStudio(server: URL?, name: String, fetch: @escaping Fetch = LocalNamer.fetchHere,
                         linked: @Sendable () async -> Bool = LocalNamer.linkedElsewhere,
                         used: @escaping @Sendable (Spend.Usage) async -> Void) async -> Result<LocalNamer, SnippetSuggest.NoModel> {
        guard let server, SnippetSuggest.isThisComputer(server) else { return .failure(.init(tr("LM Studio is set to another computer"))) }
        var client = ChatClient.lmStudio(server: server, model: name)
        client.timeout = 60
        guard let list = try? await fetch(URLRequest(url: client.modelsURL, timeoutInterval: 5)), let models = try? ChatClient.parseModels(list) else {
            return .failure(.init(tr("LM Studio is not running")))
        }
        // Asked for a model it does not have, LM Studio answers with any other.
        guard models.contains(name) else { return .failure(.init(tr("LM Studio does not have %@", name))) }
        guard await !linked() else { return .failure(.init(tr("LM Studio is linked to another computer"))) }
        return .success(LocalNamer(model: .lmStudio) { [client] question in
            // Room for a thinking model to think before its few words.
            let request = try client.request(system: question.system, user: question.user, maxTokens: 800, temperature: 0)
            let data: Data
            do { data = try await fetch(request) } catch is CancellationError { throw CancellationError() } catch {
                if Task.isCancelled { throw CancellationError() }
                throw SnippetSuggest.NoModel(tr("LM Studio is not running"))
            }
            let answer = try ChatClient.parseReply(data)
            await used(answer.usage ?? Spend.Usage(promptTokens: 0, completionTokens: 0, cost: 0))
            return answer.text
        })
    }

    struct NotHere: Error {}

    /// The only way out of this file: to this computer, straight, or nowhere.
    static let fetchHere: Fetch = { request in
        guard let url = request.url, SnippetSuggest.isThisComputer(url) else { throw NotHere() }
        let session = URLSession(configuration: straight(), delegate: NoRedirects(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        return try await session.data(for: request).0
    }

    /// No proxy (one could carry even a local address away), nothing kept on disk.
    static func straight() -> URLSessionConfiguration {
        let made = URLSessionConfiguration.ephemeral
        made.connectionProxyDictionary = [:]
        return made
    }

    /// A server here may not send the question on to another address.
    final class NoRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? { nil }
    }

    /// LM Studio's *LM Link* lets another machine's model answer at this one's address, and its server
    /// does not say so. Its own `lms` tool does; without it, or without a clear answer, it counts as linked.
    static let linkedElsewhere: @Sendable () async -> Bool = {
        let lms = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".lmstudio/bin/lms")
        guard FileManager.default.isExecutableFile(atPath: lms.path) else { return true }
        return await withCheckedContinuation { done in
            DispatchQueue.global(qos: .utility).async {
                let process = Process(), out = Pipe()
                process.executableURL = lms
                process.arguments = ["link", "status", "--json"]
                process.standardOutput = out
                process.standardError = FileHandle.nullDevice
                guard (try? process.run()) != nil else { done.resume(returning: true); return }
                let limit = DispatchWorkItem { process.terminate() }
                DispatchQueue.global().asyncAfter(deadline: .now() + 15, execute: limit)
                let said = out.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                limit.cancel()
                done.resume(returning: process.terminationStatus != 0 || SnippetSuggest.isLinkedElsewhere(said))
            }
        }
    }
}
