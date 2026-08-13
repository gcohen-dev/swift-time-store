import ComposableArchitecture

@CasePathable
public enum TimeTravelAction<Base: Reducer> {
  case app(Base.Action)
  case timeTravel(to: Int)
  case resumeLive
}
