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

## Login

- `SessionCubit` (um só) diz quem usa o app; o `go_router` redireciona por `sessionRedirect` em `lib/routes.dart`. Tela não navega depois de entrar ou sair: muda o estado.
- Google: seletor nativo (`google_sign_in`), que devolve um token para `POST /auth/app/google`. Precisa, no Google Cloud do cliente web, de um cliente Android com `com.euzerei.app` e o SHA-1 de quem assina o build (debug agora; Play na publicação).
- Discord: Custom Tab com PKCE, volta por `com.euzerei.app://auth` (`CallbackActivity` no `AndroidManifest.xml`) e troca o código em `POST /auth/app/exchange`.
- Login por e-mail e troca do código mandam `x-client: app`, que pede à API a sessão de 90 dias.
- Os links de confirmação e de redefinição de senha abrem o site.
- No `lib`, e-mail ou senha errados respondem **400** (`ClientError`), não 401.
- A splash só anima depois do primeiro quadro chegar à tela; antes disso a abertura nativa a esconde.
- "Continuar sem conta" não é lembrado entre aberturas (rever na Fase 2).

## Arquitetura

- `presentation -> domain <- data <- infrastructure`; `domain/` não importa Flutter nem `dio`.
- Repositórios e usecases devolvem `AsyncResult<T>`; só `data/` captura exceção.
- Tema em `lib/src/core/theme/` (só escuro). Não usar cor solta nas telas.

## Git

Nunca adicionar `Co-Authored-By` em commits nem "Generated with Claude Code" em PRs.
