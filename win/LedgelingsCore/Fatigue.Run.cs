namespace Ledgelings.Core;

public static partial class Fatigue
{
    /// <summary>
    /// The reaction test as it runs, the Mac's <c>Fatigue.Run</c>, fed two kinds of time on one clock (seconds):
    /// <see cref="Frame"/> with each rendered frame's time (on Windows <c>CompositionTarget.Rendering</c>'s
    /// <c>RenderingTime</c> mapped onto the clock), a stimulus due by then starting on that frame with that frame's time
    /// as its onset; and <see cref="Press"/> with the input message's own time. The reaction time is press minus onset.
    /// </summary>
    public sealed class Run
    {
        public enum PhaseKind { Waiting, Stimulus, Feedback, Done }

        /// <summary>Where the test stands: the next stimulus's time (<c>Due</c>), the running counter's
        /// <c>Onset</c>, or the feedback shown until <c>Until</c> (<c>Rt</c> null for "too early").</summary>
        public readonly record struct Phase(PhaseKind Kind, double Due = 0, double? Onset = null, double? Rt = null, double Until = 0);

        public enum ShownKind { Blank, Counter, Result, TooEarly, Done }

        /// <summary>What the screen shows: the counter or result in whole ms.</summary>
        public readonly record struct Shown(ShownKind Kind, int Ms = 0);

        private readonly Random rng;
        private readonly List<Trial> trials = new();
        private readonly List<double> gaps = new();
        private double? lastFrame;

        public double Seconds { get; }
        public double Start { get; }
        public Phase Now { get; private set; }
        public IReadOnlyList<Trial> Trials => trials;
        public IReadOnlyList<double> FrameGaps => gaps;
        public bool IsDone => Now.Kind == PhaseKind.Done;

        public Run(double seconds, double start, Random? rng = null)
        {
            Seconds = seconds;
            Start = start;
            this.rng = rng ?? new Random();
            Now = new Phase(PhaseKind.Waiting, Due: start + NextInterval(this.rng));
        }

        private double Next(double t) => t + NextInterval(rng);

        /// <summary>A frame presented at <paramref name="t"/>: starts a due stimulus, ends feedback, times out a stimulus
        /// left too long, and ends the test once its time is up and no stimulus is on screen.</summary>
        public void Frame(double t)
        {
            if (lastFrame is { } last && t > last) gaps.Add(t - last);
            lastFrame = t;
            switch (Now.Kind)
            {
                case PhaseKind.Waiting:
                    if (t - Start >= Seconds) { Now = new Phase(PhaseKind.Done); return; }
                    if (t >= Now.Due) Now = new Phase(PhaseKind.Stimulus, Now.Due, Onset: t);
                    break;
                case PhaseKind.Stimulus:
                    if (Now.Onset is not { } onset) { Now = Now with { Onset = t }; return; }
                    if ((t - onset) * 1000 >= Timeout)
                    {
                        trials.Add(new Trial(onset - Start, Timeout, null, true));
                        Now = new Phase(PhaseKind.Feedback, Next(t), Rt: Timeout, Until: t + FeedbackSeconds);
                    }
                    break;
                case PhaseKind.Feedback:
                    if (t >= Now.Until)
                    {
                        if (t - Start >= Seconds) { Now = new Phase(PhaseKind.Done); return; }
                        Now = t >= Now.Due ? new Phase(PhaseKind.Stimulus, Now.Due, Onset: t) : new Phase(PhaseKind.Waiting, Now.Due);
                    }
                    break;
            }
        }

        /// <summary>A press at <paramref name="t"/>: on a running counter a reaction, shown a second; with nothing on
        /// screen a false start, "too early", and the wait starts over. Null once the test is done.</summary>
        public Trial? Press(double t, Input? input)
        {
            if (Now.Kind == PhaseKind.Done) return null;
            if (Now.Kind == PhaseKind.Stimulus && Now.Onset is { } onset && t >= onset)
            {
                var rt = (t - onset) * 1000;
                var trial = new Trial(onset - Start, rt, input);
                trials.Add(trial);
                var due = Next(t);
                Now = new Phase(PhaseKind.Feedback, due, Rt: trial.IsFalseStart ? null : rt, Until: Math.Min(t + FeedbackSeconds, due));
                return trial;
            }
            var early = new Trial(t - Start, null, input);
            trials.Add(early);
            var next = Next(t);
            Now = new Phase(PhaseKind.Feedback, next, Rt: null, Until: Math.Min(t + FeedbackSeconds, next));
            return early;
        }

        public Shown ShownAt(double t) => Now.Kind switch
        {
            PhaseKind.Waiting => new Shown(ShownKind.Blank),
            PhaseKind.Stimulus => new Shown(ShownKind.Counter, (int)Math.Floor((t - (Now.Onset ?? t)) * 1000)),
            PhaseKind.Feedback => Now.Rt is { } rt ? new Shown(ShownKind.Result, (int)Math.Round(rt)) : new Shown(ShownKind.TooEarly),
            _ => new Shown(ShownKind.Done),
        };

        /// <summary>The refresh rate the frames came at (the median gap, rounded); null before two frames.</summary>
        public int? RefreshHz => Median(gaps) is { } gap && gap > 0 ? (int)Math.Round(1 / gap) : null;

        /// <summary>The input most presses were made with.</summary>
        public Input? Input => trials.Where(t => t.Input.HasValue).GroupBy(t => t.Input!.Value).OrderByDescending(g => g.Count()).Select(g => (Input?)g.Key).FirstOrDefault();
    }
}
