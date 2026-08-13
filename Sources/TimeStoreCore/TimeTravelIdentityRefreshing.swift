/// Opt-in hook for refreshing observation identity across a **nested** state
/// tree on time-travel restore.
///
/// Time-travel restores state by wholesale assignment (`state = snapshot`). TCA
/// drives a scoped store's view updates off that state slice's `_$id`, and a
/// snapshot is a value copy that preserves every `_$id` — so without help,
/// pushed/presented child screens don't re-render on scrub. A struct's
/// `@ObservableState` `_$willModify()` only bumps its *own* id (it doesn't
/// recurse), and reflection can't mutate nested value-type fields, so the state
/// itself must walk its children.
///
/// Conform a feature's `State` (and its child states) and, in
/// `refreshTimeTravelIdentity()`, call `_$willModify()` on `self` and then
/// recurse into every nested `@ObservableState` value (navigation stacks,
/// `@Presents` children, etc.). Non-conforming states fall back to a shallow,
/// root-only bump — fine for features whose whole state the on-screen view
/// observes directly.
public protocol TimeTravelIdentityRefreshing {
  mutating func refreshTimeTravelIdentity()
}
