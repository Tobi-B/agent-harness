---
name: "design-patterns"
description: |
  Pick a design pattern for a concrete design problem — or decide that none
  is needed — and write down why, including the simpler option that was
  rejected. Marks the choice in Mermaid diagrams (`%% pattern:` lines, role
  stereotypes in class diagrams). Use while designing an iteration, a module
  or a refactoring, when choosing between patterns (Strategy or State?
  Decorator or Proxy?), or when reviewing a design for patterns that are not
  needed. Language-neutral.
---

# Design Patterns

A pattern is worth its indirection only if it answers a variation or a
coupling that exists **now** — in the stories being built, not in ones that
might come. The default answer is "no pattern"; a pattern has to win against
the simplest thing that works.

## Choose: ask in this order

1. **What varies, and is the variation real today?** Name the two or more
   concrete cases from the stories. Only one case → no pattern.
2. **Would a plain function, a parameter, a table/map or one conditional
   do?** If yes, use that and say so.
3. **What kind of problem is it?**
   - *creating* objects — which class, how many steps, how many variants;
   - *wrapping* one object in another — add behaviour, change interface,
     control access, simplify;
   - *structure* — trees, traversal, two independent dimensions;
   - *communication* — who tells whom, requests as objects, state-driven
     behaviour;
   - *data access* — keeping storage out of the domain.
4. **Pick from the catalogue** row for that kind. Read the "not when"
   column before deciding; confusable pairs are listed below.
5. **Prefer the language's own form** where it covers the pattern: a
   function type for Strategy, a module or injected instance for Singleton,
   an iterator protocol for Iterator, a `sealed` type / match for Visitor.

## Catalogue

| Pattern | Use when | Not when | Simpler option | Roles to mark |
|---|---|---|---|---|
| **Creating** |||||
| Factory Method / Factory | which concrete class depends on input or config | there is one class | call the constructor | `Creator`, `Product` |
| Abstract Factory | whole families of objects must match (theme, platform) | one family | one factory function | `AbstractFactory`, `ConcreteFactory`, `Product` |
| Builder | many optional parts, staged or validated construction | a few parameters | named/default arguments | `Builder`, `Product` |
| Prototype | copies with small changes, costly construction | construction is cheap | copy/`with` helper | `Prototype` |
| Singleton | exactly one instance is a domain fact | "convenient global" | pass the instance in | `Singleton` |
| **Wrapping** |||||
| Adapter | an existing interface does not fit the one you need | you own both sides | change the caller | `Target`, `Adapter`, `Adaptee` |
| Decorator | behaviour added in combinations, at runtime | one fixed extra | a wrapping function | `Component`, `Decorator` |
| Proxy | control access: lazy, remote, cached, checked | no access concern | call directly | `Subject`, `Proxy` |
| Facade | callers need one simple entry into a subsystem | the subsystem is small | a module with few functions | `Facade` |
| **Structure** |||||
| Composite | part–whole trees, leaves and groups treated alike | flat lists | a list | `Component`, `Leaf`, `Composite` |
| Iterator | traverse without exposing internals | the language iterates already | built-in iteration | `Iterator`, `Aggregate` |
| Bridge | two independent dimensions would multiply subclasses | one dimension | Strategy or parameter | `Abstraction`, `Implementor` |
| **Communication** |||||
| Strategy | an algorithm is chosen per call or per configuration | it changes with the object's own state (→ State) | a function argument | `Context`, `Strategy`, `ConcreteStrategy` |
| State | behaviour depends on a lifecycle with explicit transitions | two states, one flag | an enum + match | `Context`, `State`, `ConcreteState` |
| Template Method | a fixed sequence with replaceable steps | steps vary independently (→ Strategy) | pass the steps as functions | `AbstractClass`, `ConcreteClass` |
| Observer | one source, several independent listeners | one listener | a direct call / callback | `Subject`, `Observer` |
| Command | requests must be queued, logged, retried or undone | executed once, directly | a function call | `Command`, `Invoker`, `Receiver` |
| Chain of Responsibility | an ordered set of handlers, each may stop the request | one handler | a list of checks | `Handler` |
| Mediator | many components talk to many and the wiring tangles | few, stable connections | direct calls | `Mediator`, `Colleague` |
| Visitor | new operations over a stable set of node types | node types change often | match on the type | `Visitor`, `Element` |
| **Data access** |||||
| Repository | domain code must not know the storage | a script over one table | direct queries in one place | `Repository` |
| Unit of Work | several changes must commit or roll back together | one write per request | the database transaction | `UnitOfWork` |
| Service Layer | several entry points (CLI, API) share use cases | one entry point | functions in the entry point | `Service` |
| DTO | data crosses a process or API boundary in a fixed shape | in-process calls | pass the domain object | `DTO` |

**Easily confused:** Strategy vs State — who switches it: the caller
(Strategy) or the object itself (State). Decorator vs Proxy — adds behaviour
vs controls access. Adapter vs Facade — makes one interface fit vs makes a
subsystem simple. Template Method vs Strategy — inheritance with fixed order
vs composition with free choice.

**Warning signs:** an interface with one implementation and no second in the
stories; a factory that only calls `new`; a class named `…Manager` doing
several jobs; inheritance deeper than three levels; a Singleton holding
shared mutable state.

## Write it down

In the design (the harness's iteration file), one row per pattern used:

```markdown
## Patterns

| Pattern | Where | Why (what varies, what it decouples) | Simpler option rejected |
|---|---|---|---|
| Strategy | `Exporter` with `CsvExport`, `JsonExport` | output format varies per call (US-004, US-005) | `if format == …` — a third format is planned in ITER-03 |
```

No pattern needed: `none — <one sentence why>`. That is a full answer.

## Show it in the diagrams

Every pattern in the table appears in at least one diagram, on its own line
— the renderer prints it on the diagram's card:

```mermaid
%% caption: Export picks its format at call time.
%% sources: US-004, US-005
%% pattern: Strategy — output format varies per call; a third format is planned
classDiagram
  class Exporter {
    <<Context>>
    +export(data, format)
  }
  class ExportFormat {
    <<Strategy>>
    +write(data) bytes
  }
  class CsvExport {
    <<ConcreteStrategy>>
  }
  class JsonExport {
    <<ConcreteStrategy>>
  }
  Exporter --> ExportFormat
  ExportFormat <|.. CsvExport
  ExportFormat <|.. JsonExport
```

- One `%% pattern:` line per pattern: `<Name> — <why, one line>`.
- In class diagrams, give each participating class its role from the
  catalogue as a stereotype (`<<Strategy>>`, `<<Context>>`). With two
  patterns on one class, name the pattern: `<<Observer: Subject>>`.
- Sequence and state diagrams carry only the `%% pattern:` line.

## Before you finish

- Every row names stories that need the variation **now**.
- Every row names a simpler option and why it lost.
- Every pattern is on a `%% pattern:` line; class diagrams show the roles.
- `none` was considered first — and is written down when it wins.
