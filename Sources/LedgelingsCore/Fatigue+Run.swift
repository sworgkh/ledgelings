import Foundation

extension Fatigue {
    /// The reaction test as it runs, fed two kinds of time on one clock (seconds,
    /// the Mac's media clock in the app, a fake one in the tests):
    ///
    /// - `frame(at:)` with each display frame's *presentation* time. A stimulus
    ///   due by then starts on that frame, and its onset is that frame's time:
    ///   when it really reached the screen, not when the code asked for it.
    /// - `press(at:input:)` with the press's own event time (key-down or
    ///   mouse-down), not the time the code got round to it.
    ///
    /// The reaction time is the press minus the onset.
    public struct Run: Sendable {
        public enum Phase: Equatable, Sendable {
            /// Nothing on screen; the next stimulus is due at `due`.
            case waiting(due: Double)
            /// The counter is running since `onset` (nil until a frame shows it).
            case stimulus(due: Double, onset: Double?)
            /// A reaction time on screen, or "too early" (rt nil), until `until`; the next stimulus at `due`.
            case feedback(rt: Double?, until: Double, due: Double)
            case done
        }

        /// What the screen shows now.
        public enum Shown: Equatable, Sendable {
            case blank
            /// The counter, in whole milliseconds.
            case counter(Int)
            /// The reaction time just stopped, ms.
            case result(Int)
            case tooEarly
            case done
        }

        public let seconds: Double
        public private(set) var start: Double
        public private(set) var phase: Phase
        public private(set) var trials: [Trial] = []
        /// Each frame's time, to measure the refresh rate the test really ran at.
        public private(set) var frameGaps: [Double] = []
        private var lastFrame: Double?
        private var rng: any RandomNumberGenerator & Sendable

        /// A test of `seconds`, starting at `start`; the first stimulus 1–4 s later.
        public init(seconds: Double, start: Double, rng: any RandomNumberGenerator & Sendable = SystemRandomNumberGenerator()) {
            self.seconds = seconds
            self.start = start
            self.rng = rng
            var r = rng
            phase = .waiting(due: start + Fatigue.nextInterval(using: &r))
            self.rng = r
        }

        private mutating func next(after t: Double) -> Double {
            var r = rng
            let due = t + Fatigue.nextInterval(using: &r)
            rng = r
            return due
        }

        public var isDone: Bool { phase == .done }
        /// Seconds of the test gone by at `t`.
        public func elapsed(at t: Double) -> Double { max(0, t - start) }

        /// A display frame presented at `t`. Starts a stimulus that is due, ends
        /// feedback, times out a stimulus left too long, and ends the test once its
        /// time is up and no stimulus is on screen.
        public mutating func frame(at t: Double) {
            if let last = lastFrame, t > last { frameGaps.append(t - last) }
            lastFrame = t
            switch phase {
            case .waiting(let due):
                if t - start >= seconds { phase = .done; return }
                if t >= due { phase = .stimulus(due: due, onset: t) }
            case .stimulus(let due, let onset):
                guard let onset else { phase = .stimulus(due: due, onset: t); return }
                if (t - onset) * 1000 >= Fatigue.timeout {
                    trials.append(Trial(at: onset - start, rt: Fatigue.timeout, timedOut: true))
                    phase = .feedback(rt: Fatigue.timeout, until: t + Fatigue.feedbackSeconds, due: next(after: t))
                }
            case .feedback(_, let until, let due):
                if t >= until {
                    if t - start >= seconds { phase = .done; return }
                    phase = t >= due ? .stimulus(due: due, onset: t) : .waiting(due: due)
                }
            case .done: break
            }
        }

        /// A press at `t`. On a running counter: a reaction, shown for a second.
        /// With nothing on screen (or the last result still showing): a false start,
        /// "too early", and the wait starts over.
        @discardableResult
        public mutating func press(at t: Double, input: Input?) -> Trial? {
            switch phase {
            case .stimulus(_, let onset?) where t >= onset:
                let rt = (t - onset) * 1000
                let trial = Trial(at: onset - start, rt: rt, input: input)
                trials.append(trial)
                let due = next(after: t)
                // A reaction too fast to be one shows "too early", as a press before the stimulus does.
                phase = .feedback(rt: trial.isFalseStart ? nil : rt, until: min(t + Fatigue.feedbackSeconds, due), due: due)
                return trial
            case .waiting, .feedback, .stimulus:
                let trial = Trial(at: t - start, rt: nil, input: input)
                trials.append(trial)
                let due = next(after: t)
                phase = .feedback(rt: nil, until: min(t + Fatigue.feedbackSeconds, due), due: due)
                return trial
            case .done:
                return nil
            }
        }

        /// What to draw on a frame presented at `t`.
        public func shown(at t: Double) -> Shown {
            switch phase {
            case .waiting: .blank
            case .stimulus(_, let onset): .counter(Int(((t - (onset ?? t)) * 1000).rounded(.down)))
            case .feedback(let rt, _, _): rt.map { .result(Int($0.rounded())) } ?? .tooEarly
            case .done: .done
            }
        }

        /// The refresh rate the frames came at, rounded to a usual one (60, 120…); nil before two frames.
        public var refreshHz: Int? {
            guard let gap = Fatigue.median(frameGaps), gap > 0 else { return nil }
            return Int((1 / gap).rounded())
        }

        /// The input most presses were made with.
        public var input: Input? {
            let used = trials.compactMap(\.input)
            return Input.allCases.max { a, b in used.filter { $0 == a }.count < used.filter { $0 == b }.count }.flatMap { used.contains($0) ? $0 : nil }
        }
    }
}
