// The factory constructor of a bounded newtype has a parameter `value`, which would hide the type.
module Names {
  newtype value = v: int | 0 <= v <= 10
}
