# Design Principles Library for Agent Synthesis

## Purpose
A comprehensive reference library for selecting design principles when synthesizing coding agents for any codebase. Use this to systematically choose appropriate principles that match the target codebase's characteristics and needs.

## Usage
```
/design-principles-library
# or reference specific sections when designing agents
```

## Selection Process
1. **Analyze codebase characteristics** (architecture, testing, domain complexity)
2. **Match principles to codebase needs** (use the Quick Selection Guide)
3. **Exclude mismatched principles** (don't force what doesn't fit)
4. **Synthesize matched principles** (combine what remains into agent design)

---

## 🏗️ Architecture Patterns

### Clean Architecture
**Principles**: Dependency inversion, layer isolation, independence of frameworks
**Use when**: 
- Layered systems with clear boundaries
- Plugin architectures 
- Complex business logic separated from UI/infrastructure
**Key Concepts**: Entities, Use Cases, Interface Adapters, Frameworks & Drivers

### Hexagonal Architecture (Ports & Adapters)
**Principles**: Core logic isolated from external concerns, symmetric design
**Use when**:
- Multiple integrations (APIs, databases, UIs)
- Testing with mock adapters
- Technology-agnostic core logic
**Key Concepts**: Ports (interfaces), Adapters (implementations), Application Core

### Domain-Driven Design (DDD)
**Principles**: Ubiquitous language, bounded contexts, aggregates, domain modeling
**Use when**:
- Complex business domains with rich logic
- Multiple teams working on different contexts
- Domain expertise is critical
**Key Concepts**: Entities, Value Objects, Aggregates, Domain Services, Repositories

### Event-Driven Architecture
**Principles**: Loose coupling via events, asynchronous communication, temporal decoupling
**Use when**:
- Reactive systems with hooks/callbacks
- Real-time updates and notifications
- Systems that need to respond to state changes
**Key Concepts**: Events, Event Handlers, Event Stores, Pub/Sub patterns

### Microservices Architecture
**Principles**: Small independent services, decentralized governance, failure isolation
**Use when**:
- Distributed teams and development
- Independent scaling requirements
- Technology diversity needs
**Key Concepts**: Service Boundaries, API Gateways, Circuit Breakers, Distributed Data

---

## 💻 Programming Paradigms

### Functional Programming
**Principles**: Immutability, pure functions, function composition, no side effects
**Use when**:
- Data transformation pipelines
- Side-effect management is critical
- Mathematical/algorithmic heavy code
**Key Concepts**: Pure Functions, Immutability, Higher-Order Functions, Monads

### Object-Oriented Programming (OOP)
**Principles**: Encapsulation, inheritance, polymorphism, abstraction
**Use when**:
- Modeling real-world entities
- Class-heavy existing codebases
- Complex state management with behavior
**Key Concepts**: Classes, Objects, Inheritance, Polymorphism, Encapsulation

### Reactive Programming
**Principles**: Asynchronous data streams, declarative, composable operations
**Use when**:
- Event streams and real-time data
- User interface interactions
- Backpressure and flow control needed
**Key Concepts**: Observables, Operators, Schedulers, Backpressure

### Actor Model
**Principles**: Message passing, isolation, supervision hierarchies, no shared state
**Use when**:
- Concurrent systems with complex state
- Distributed computing
- Fault-tolerant systems with supervision
**Key Concepts**: Actors, Messages, Mailboxes, Supervision Trees

---

## 🔧 Development Practices

### Test-Driven Development (TDD)
**Principles**: Red-Green-Refactor cycle, tests first, emergent design
**Use when**:
- High test coverage requirements
- Quality and maintainability focus
- Complex logic that benefits from specification
**Key Concepts**: Unit Tests, Integration Tests, Test Doubles, Refactoring

### Continuous Delivery/Deployment
**Principles**: Pipeline automation, incremental releases, deployment pipeline
**Use when**:
- Frequent deployments required
- DevOps culture and practices
- Automated testing and validation
**Key Concepts**: Build Pipelines, Automated Testing, Feature Flags, Blue-Green Deployment

### SOLID Principles
**Principles**: 
- **S**ingle Responsibility: One reason to change
- **O**pen/Closed: Open for extension, closed for modification
- **L**iskov Substitution: Substitutable derived classes
- **I**nterface Segregation: Many specific interfaces vs one general
- **D**ependency Inversion: Depend on abstractions, not concretions

**Use when**:
- Object-oriented codebases
- Class-heavy systems
- Maintainability and extensibility critical
**Key Concepts**: Single Responsibility, Dependency Injection, Interface Design

---

## 🔄 System Philosophies

### Unix Philosophy
**Principles**: 
- Do one thing and do it well
- Text streams as universal interface
- Small, composable tools
- "Worse is better" simplicity

**Use when**:
- CLI tools and scripts
- Pipeline-based processing
- Simple, composable components
**Key Concepts**: Pipes, Text Streams, Small Tools, Composition

### 12-Factor App
**Principles**: 
1. Codebase - One codebase, many deploys
2. Dependencies - Explicitly declare and isolate
3. Config - Store in environment
4. Backing Services - Treat as attached resources
5. Build/Release/Run - Strictly separate stages
6. Processes - Execute as stateless processes
7. Port Binding - Export services via port binding
8. Concurrency - Scale out via process model
9. Disposability - Fast startup and graceful shutdown
10. Dev/Prod Parity - Keep environments similar
11. Logs - Treat as event streams
12. Admin Processes - Run as one-off processes

**Use when**:
- Cloud-native applications
- SaaS applications
- Scalable web services
**Key Concepts**: Stateless Processes, Environment Config, Disposability

### Reactive Manifesto
**Principles**: 
- **Responsive**: React to users
- **Resilient**: React to failure  
- **Elastic**: React to load
- **Message-Driven**: React to events

**Use when**:
- Reactive systems with high load
- Systems requiring resilience
- Event-driven architectures
**Key Concepts**: Asynchronous Message-Passing, Isolation, Supervision

---

## 🎯 Quick Selection Guide

### By Codebase Characteristics

| **Codebase Has...** | **Primary Principle** | **Secondary Principle** | **Rationale** |
|---------------------|----------------------|------------------------|---------------|
| Plugin/modular system | Clean Architecture | Hexagonal Architecture | Maintains boundaries, supports extensions |
| Complex business logic | Domain-Driven Design | Clean Architecture | Models domain accurately, separates concerns |
| High test coverage (>80%) | Test-Driven Development | Continuous Delivery | Maintains quality, enables frequent releases |
| Event/hook system | Event-Driven Architecture | Reactive Programming | Leverages existing patterns, enhances responsiveness |
| Heavy OOP (classes/objects) | SOLID Principles | Object-Oriented Programming | Improves existing OOP design |
| Functional style code | Functional Programming | Unix Philosophy | Maintains paradigm consistency |
| Distributed/concurrent | Actor Model | Microservices Architecture | Handles concurrency, enables scaling |
| Web application | 12-Factor App | Reactive Manifesto | Cloud deployment ready, responsive |
| CLI/scripts | Unix Philosophy | Functional Programming | Simple, composable, pipeline-friendly |
| Real-time updates | Reactive Programming | Event-Driven Architecture | Handles streams, maintains responsiveness |

### By Agent Goals

| **Agent Goal** | **Recommended Principles** | **Why** |
|---------------|---------------------------|---------|
| Maintain existing patterns | DDD + Clean Architecture | Respects domain, preserves structure |
| Add new features | Hexagonal + Event-Driven | Isolates changes, maintains loose coupling |
| Improve code quality | TDD + SOLID | Tests ensure correctness, SOLID improves design |
| Refactor legacy code | Clean Architecture + TDD | Creates boundaries, validates changes |
| Build CLI tools | Unix Philosophy + Functional | Simple, composable, testable |
| Scale system | Microservices + Actor Model | Enables distribution, handles concurrency |
| Deploy frequently | 12-Factor + Continuous Delivery | Deployment ready, automated pipeline |

### Common Principle Combinations

**"Clean Domain Agent"**: Clean Architecture + Domain-Driven Design
- For complex business applications with layered architecture

**"Reactive Event Agent"**: Event-Driven Architecture + Reactive Programming  
- For real-time, responsive systems with event streams

**"Functional Unix Agent"**: Unix Philosophy + Functional Programming
- For simple, composable CLI tools and scripts

**"Solid Test Agent"**: SOLID Principles + Test-Driven Development
- For OOP codebases requiring quality improvements

**"12-Factor Micro Agent"**: 12-Factor App + Microservices Architecture
- For cloud-native, scalable web applications

---

## Integration Notes

This library complements the existing **12-Factor Agents** orchestration system:
- **12-Factor Agents**: How agents coordinate and communicate
- **Design Principles Library**: What principles guide agent behavior on codebases

Use together for comprehensive agent design:
1. Apply 12-Factor Agent patterns for agent coordination
2. Select design principles from this library for coding behavior
3. Synthesize into domain-specific agent specifications

## Examples

**For a React SPA with Redux:**
- Codebase: Complex state, component-based, high interactivity
- Principles: Functional Programming + Reactive Programming + TDD
- Agent: "Functional Reactive Test Agent"

**For a Django REST API:**
- Codebase: OOP framework, complex business logic, web service  
- Principles: Domain-Driven Design + SOLID + 12-Factor App
- Agent: "Domain SOLID 12-Factor Agent"

**For a CLI data processing tool:**
- Codebase: Script-based, data transformation, pipeline processing
- Principles: Unix Philosophy + Functional Programming
- Agent: "Functional Unix Agent"