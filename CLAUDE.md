# EuZerei (app)

App Flutter do EuZerei, Android primeiro. Consome a mesma API do site (`~/Projects/lib`) e segue a identidade visual do front (`~/Projects/lib-front-end`). `applicationId`: `com.euzerei.app`.

Arquitetura Clean + BLoC, partindo de [base_clean_arch_bloc](https://github.com/tecrodrigocastro/base_clean_arch_bloc) (MIT). Convenções em `.claude/rules/`; para uma feature nova, a skill `new-feature`.

## Comandos

```bash
flutter pub get
flutter analyze
flutter test
```

## Rodar contra o `lib` local

Suba o `lib` e o Vite do front (porta 5173, que faz o proxy de `/api`):

```bash
adb reverse tcp:5173 tcp:5173
flutter run --dart-define=API_URL=http://localhost:5173/api
```

Sem `--dart-define`, o app usa produção (`https://euzereiapp.vercel.app/api`). HTTP só é aceito no build de debug.

## Sessão

A API só trabalha com cookie. Regras que não podem quebrar (`lib/src/core/session/`):

- Um único `Dio`, cookie jar e `SessionManager` (singletons no get_it).
- `SessionInterceptor` vem antes do `CookieManager`.
- Só `POST /auth/refresh` estende a sessão, e ele rotaciona o token: nada usa o cookie antigo enquanto ele roda.
- O `cookie_jar` envia cookie `Secure` também por HTTP, e o `dart:io` não segue a política de rede do Android. Fora do debug, o `DioFactory` recusa URL que não seja `https`.
- Rota pública nova em `/auth/*` entra em `_publicPaths`.
- Log nunca inclui corpo, query ou cabeçalho.

## Arquitetura

- `presentation -> domain <- data <- infrastructure`; `domain/` não importa Flutter nem `dio`.
- Repositórios e usecases devolvem `AsyncResult<T>`; só `data/` captura exceção.
- Tema em `lib/src/core/theme/` (só escuro). Não usar cor solta nas telas.

## Git

Nunca adicionar `Co-Authored-By` em commits nem "Generated with Claude Code" em PRs.
