# Officemate Backend - Agent Context

This file provides context, conventions, and guidelines for AI agents working on the Officemate Backend project.

## 1. Project Identity
- **Name**: Officemate Backend
- **Type**: Modular Monolith
- **Core Stack**: Java 17, Spring Boot 3.2.0, Gradle 8.5
- **Infrastructure**: Docker, AWS (LocalStack for dev), PostgreSQL, Redis, DynamoDB

## 2. Architectural Patterns
The project follows a **Modular Monolith** architecture.
- **Root Package**: \com.officemate\
- **Modules**: Business features are encapsulated in \src/main/java/com/officemate/modules/\ (e.g., \uth\, \profile\, \wallet\).
- **Shared Kernel**: Common code (DTOs, Utilities, Exceptions) resides in \src/main/java/com/officemate/shared/\.
- **Layered Design**:
  - **Controller**: Handles HTTP requests/responses. *Do not put business logic here.*
  - **Service**: Contains business logic.
  - **Repository**: Handles data access (JPA or DynamoDB).
  - **Entity**: Database representation.

## 3. Coding Standards & Conventions
- **Naming**:
  - Classes: \PascalCase\
  - Methods/Variables: \camelCase\
  - Constants: \UPPER_SNAKE_CASE\
- **DTOs**: Always use DTOs for API requests/responses. Never expose Entities directly in Controllers.
  - Location: \com.officemate.shared.dto\ (or module-specific DTO packages).
- **Exception Handling**:
  - Use the centralized global exception handler in \com.officemate.shared.exception\.
  - Throw custom exceptions rather than generic \RuntimeException\.
- **Logging**: Use SLF4J. Log meaningful events, especially in the Service layer.

## 4. Database Strategy
- **PostgreSQL**: Primary relational store (User data, Wallets, etc.). Accessed via Spring Data JPA.
- **DynamoDB**: High-volume/Real-time data (Route preferences, Ride tracking). Accessed via AWS SDK v2.
- **Redis**: Session management and OTP caching.

## 5. Security
- **Mechanism**: Spring Security + JWT.
- **Filters**: \JwtAuthenticationFilter\, \RateLimitingFilter\, \InputSanitizationFilter\.
- **Context**: Security context is managed via \SecurityContextHolder\.

## 6. Testing Guidelines
- **Frameworks**: JUnit 5, Mockito, Spring Boot Test.
- **Integration Tests**: heavily emphasized. Located in \src/test/java/com/officemate/integration/\.
  - Naming: \*IntegrationTest.java\
  - Strategy: Use \@SpringBootTest\ to validate full application slices.
- **Unit Tests**: Use for complex business logic in Services.

## 7. Common Commands (Makefile)
- **Setup**: \make setup\ (Creates .env)
- **Start Infra**: \make docker-up\ (Starts DBs, LocalStack)
- **Build**: \make build\
- **Test**: \make test\
- **Run App**: \make run\ (BootRun)
- **Migrations**: \make migrate\

