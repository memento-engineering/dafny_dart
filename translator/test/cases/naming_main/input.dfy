// A Dart library with a function `main` is a program, so `Main` gets another name.
module Entry {
  function Main(text: string): string {
    text
  }

  function Again(main: string): string {
    Main(main)
  }
}
