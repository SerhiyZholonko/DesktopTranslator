# Code style (Translator)

Дотримуємось `~/.claude/rules/ios-code-style.md`. Додатково:
- Swift 6, strict concurrency complete, deployment macOS 26.
- Без force unwrap, без `AnyView`, без `DispatchQueue`.
- `[weak self]` у `Task` і замиканнях.
- Один тип на файл.
