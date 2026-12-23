// Generic datatypes and functions keep their type parameters, and every use names its type
// arguments.
module Generic {
  datatype Option<T> = None | Some(value: T)

  datatype Result<T, E> = Ok(value: T) | Err(error: E)

  datatype Box<T> = Box(item: T)

  function GetOr<T>(option: Option<T>, fallback: T): T {
    match option
    case None => fallback
    case Some(value) => value
  }

  function Flatten<T>(option: Option<Option<T>>): Option<T> {
    match option
    case Some(Some(value)) => Some(value)
    case _ => None
  }

  function OkOr<T>(option: Option<T>, error: string): Result<T, string> {
    match option
    case None => Err(error)
    case Some(value) => Ok(value)
  }

  function Unbox<T>(box: Box<T>): T {
    box.item
  }

  function Rebox<T>(option: Option<Box<T>>): Box<Option<T>> {
    match option
    case None => Box(None)
    case Some(Box(item)) => Box(Some(item))
  }

  predicate IsSome<T>(option: Option<T>) {
    option.Some?
  }

  function Accepted(): Option<string> {
    Some("accepted")
  }

  function AcceptedOrEmpty(wanted: bool): string {
    GetOr(if wanted then Accepted() else None, "")
  }
}
