// A datatype with several constructors becomes a sealed class with one final subclass each.
module Citations {
  /** Where a citation points. Every constructor has the field [text]. */
  datatype Target = Local(text: string) | Remote(register: string, text: string)

  /** The state of an entry. */
  datatype Status = Accepted | Rejected | Superseded(successor: Target)

  function TextOf(target: Target): string {
    target.text
  }

  predicate IsRemote(target: Target) {
    target.Remote?
  }

  predicate IsLive(status: Status) {
    !status.Rejected? && !status.Superseded?
  }

  function Describe(status: Status): string {
    match status
    case Accepted => "accepted"
    case Rejected => "rejected"
    case Superseded(successor) => "superseded by " + successor.text
  }

  function Supersede(target: Target): Status {
    Superseded(target)
  }

  function Reject(): Status {
    Rejected
  }

  predicate Same(a: Status, b: Status) {
    a == b
  }
}
