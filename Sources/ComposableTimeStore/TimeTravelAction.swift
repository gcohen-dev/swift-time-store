import ComposableArchitecture

@CasePathable
public enum TimeTravelAction<Base: TimeTravelBaseReducer> {
  case app(Base.Action)
  case timeTravel(to: Int)
  case resumeLive
}
