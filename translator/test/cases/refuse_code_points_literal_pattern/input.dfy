// With --code-points a string is a ValueString, which is no Dart constant, so its literal is no pattern.
module Texts {
  predicate IsAccepted(status: string) {
    match status
    case "accepted" => true
    case _ => false
  }
}
