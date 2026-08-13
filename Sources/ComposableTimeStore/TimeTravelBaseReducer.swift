import ComposableArchitecture

#if compiler(>=6.2)
  /// The constraint every `Base` reducer in this module is written against.
  ///
  /// This is `Reducer` plus, on Swift 6.2 and later, `SendableMetatype`.
  ///
  /// ## Why the extra constraint exists
  ///
  /// ``TimeTravelAction`` is `@CasePathable`, and the macro expands to closures
  /// that pattern-match on the enum — which means they capture
  /// `TimeTravelAction<Base>.Type`, and therefore `Base.Type`. Under Swift
  /// 6.2's `SendableMetatypes` checking those captures are diagnosed:
  ///
  /// ```
  /// warning: capture of non-Sendable type 'Base.Type' in an isolated closure
  /// ```
  ///
  /// Constraining `Base` to `SendableMetatype` is the fix the diagnostic asks
  /// for. It costs consumers essentially nothing: every non-generic concrete
  /// type conforms implicitly, so a normal `@Reducer struct AppFeature` already
  /// satisfies it without writing anything.
  ///
  /// ## Why it's spelled as a `#if compiler` alias
  ///
  /// `SendableMetatype` doesn't exist before Swift 6.2. Naming it directly in
  /// the four generic signatures that need it would make the package fail to
  /// compile on a Swift 6.1 toolchain, which the manifest's
  /// `swift-tools-version: 6.1` promises to support. Routing the constraint
  /// through one alias keeps a 6.1 toolchain building (the alias degrades to
  /// plain `Reducer`) while leaving a 6.2-or-later toolchain warning-free, and
  /// confines the conditional compilation to this one declaration instead of
  /// duplicating four public declarations behind `#if`.
  ///
  /// The constraint is deliberately introduced *before* 0.1.0 is tagged:
  /// tightening a public generic parameter afterwards would be a source-breaking
  /// change.
  public typealias TimeTravelBaseReducer = Reducer & SendableMetatype
#else
  /// The constraint every `Base` reducer in this module is written against.
  ///
  /// On Swift 6.1 this is just `Reducer`; on Swift 6.2 and later it also
  /// requires `SendableMetatype`. See the 6.2 declaration of this alias for the
  /// full rationale.
  public typealias TimeTravelBaseReducer = Reducer
#endif
