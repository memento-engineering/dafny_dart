// A field that only some constructors have is read with match, not with a dot.
module Statuses {
  datatype Status = Accepted | Superseded(successor: string)

  function SuccessorOf(status: Status): string {
    if status.Superseded? then status.successor else ""
  }
}
