# Relatório de Auditoria — Projeto IPTV-FLUTTER+RUST (SinalPlay)

## What this repo does:

Este repositório é um player de IPTV chamado "SinalPlay" com três partes: (1) um backend em Bun (`backend/index.js`, porta 8787) que faz proxy de playlists M3U do iptv-org, raspa o Pobreflix para filmes/séries e proxya streams de vídeo; (2) um backend em Rust/Axum (`backend/src/main.rs`, porta 8787) que faz apenas proxy de M3U e não é iniciado pelo script de arranque; (3) um frontend Flutter (`frontend/`) para Web e Android TV que consome esses endpoints. Carga assumida: uso pessoal / pequena residência, um ou poucos usuários em rede local.

---

## Must fix

1. **Dois backends disputam a mesma porta 8787** (`backend/index.js` e `backend/src/main.rs`)
   - **O que é:** O arquivo `index.js` (Bun) e o `main.rs` (Rust/axum) vinculam ambos a `127.0.0.1:8787`. O `start.bat` só inicia o Bun; o binário Rust fica inutilizado.
   - **Problema:** Se alguém compilar e rodar o backend Rust, ele falhará ao vincular a porta porque o Bun já a ocupa, ou vice-versa, criando comportamento imprevisível.
   - **Fix:** Remover o backend Rust duplicado ou fazer o `start.bat` iniciar apenas um backend, com os endpoints que o Flutter realmente usa.
   - **Se pular:** Conflito de porta silencioso; o app Flutter quebra se o backend errado estiver no ar.

2. **`eval()` executa JavaScript remoto não confiável** (`backend/index.js:348-355`)
   - **O que é:** A função `handleExtractVideo` baixa um `<script>` do Pobreflix, extrai o conteúdo com regex e executa `eval(code)` no servidor.
   - **Problema:** Código arbitrário de um terceiro executa com privilégios totais do servidor. Se o Pobreflix for comprometido ou retornar JS malicioso, o servidor é totalmente comprometido (execução remota de código).
   - **Fix:** Remover o `eval()` completamente. Extrair a URL direta por parsing seguro ou por regex, sem executar código remoto.
   - **Se pular:** Risco crítico de comprometimento total do servidor backend.

3. **Open proxy / SSRF sem validação de URL** (`backend/index.js:257-298`, `handleProxy` e `handleVideoProxy`)
   - **O que é:** Qualquer URL passada no parâmetro `?url=` é buscada diretamente pelo servidor via `fetch`.
   - **Problema:** Não há allowlist nem bloqueio de endereços internos. Atacante pode usar o servidor para fazer requisições à rede local (SSRF), acessar metadados de nuvem ou mascarar a origem de ataques.
   - **Fix:** Validar a URL alvo — permitir apenas hosts públicos esperados, bloquear endereços privados (`127.0.0.0/8`, `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `localhost`) e limitar métodos/headers.
   - **Se pular:** O servidor se torna um proxy aberto abusoável para SSRF e ataques encaminhados.

4. **Backend Rust incompleto — faltam endpoints consumidos pelo Flutter** (`backend/src/main.rs`)
   - **O que é:** O `main.rs` implementa apenas `/m3u` e `/proxy`. O Flutter chama também `/movies`, `/series`, `/search`, `/seriesDetail`, `/playerData`, `/extractVideo`, `/videoProxy`, `/channelStatus`.
   - **Problema:** Se o Rust backend for usado no lugar do Bun, o app Flutter quebra completamente — todas as telas de filmes, séries, busca e player retornam 404.
   - **Fix:** Implementar todos os endpoints no Rust ou remover o backend Rust (já que o Bun é o que está em produção).
   - **Se pular:** O app não funciona com o backend Rust; código morto e confuso.

5. **GuideScreen acessa canal dummy vazio sem checagem** (`frontend/lib/features/guide/guide_screen.dart:51-53`)
   - **O que é:** `firstWhere` com `orElse` retorna um `Channel(id: '', name: '', url: '')` quando a lista está vazia, e o código acessa `selected.id` e `selected.name` depois.
   - **Problema:** Quando não há canais, a UI exibe dados vazios ou estranhos sem indicar erro claro.
   - **Fix:** Verificar `hasSelected` antes de renderizar o painel do canal selecionado; mostrar "nenhum canal" quando a lista estiver vazia.
   - **Se pular:** Tela do guia exibe dados inválidos quando não há canais disponíveis.

6. **Sem timeout nas requisições HTTP do Flutter** (`frontend/lib/data/channel_repository.dart`)
   - **O que é:** `http.get` é chamado sem `timeout` em todos os métodos (`fetchChannels`, `fetchMovies`, `fetchSearch`, etc.).
   - **Problema:** Se o backend travar ou não responder, o app fica em loading infinito sem feedback ao usuário.
   - **Fix:** Adicionar `timeout` (ex.: 10–15s) a todas as chamadas `http.get` e tratar `TimeoutException` com mensagem de erro amigável.
   - **Se pular:** App trava visualmente quando o backend está lento ou indisponível.

---

## Should fix

7. **Código Rust duplicado e morto** (`backend/Cargo.toml`, `backend/src/main.rs`)
   - **O que é:** Um backend Rust completo e separado que não é iniciado por nenhum script e não implementa a API que o Flutter precisa.
   - **Problema:** Código duplicado que precisa ser mantido, testado e entendido por desenvolvedores futuros sem agrega valor.
   - **Fix:** Remover `Cargo.toml`, `src/main.rs` e `target/` do Rust, ou integrar os endpoints faltantes e atualizar o `start.bat`.
   - **Se pular:** Dívida técnica contínua; desenvolvedores perdem tempo tentando entender por que dois backends existem.

8. **Sem testes de integração para o backend** (`backend/` — nenhum arquivo de teste)
   - **O que é:** Não há testes para nenhum endpoint do backend Bun (`/m3u`, `/proxy`, `/movies`, etc.).
   - **Problema:** Qualquer mudança no `index.js` pode quebrar o proxy, o parsing de M3U ou o player sem ser detectada.
   - **Fix:** Adicionar testes (ex.: com `bun test` ou `supertest`) que validem resposta do M3U, proxy de vídeo e endpoints de catálogo.
   - **Se pular:** Regressões no backend só são descobertas manualmente ou em produção.

9. **`channelStatus` mutado parcialmente durante verificação** (`backend/index.js:135-154`, `verifyChannels`)
   - **O que é:** `verifyChannels` publica resultados parciais em `channelStatus` a cada lote (`channelStatus = { ...channelStatus, ...status }`) antes de terminar.
   - **Problema:** Leitura concorrente no endpoint `/channelStatus` pode ver um estado inconsistente (alguns canais com status novo, outros com status antigo ou ausente).
   - **Fix:** Somente atribuir `channelStatus = status` após concluir todos os lotes (já feito na linha 149, remover a atribuição parcial da linha 147).
   - **Se pular:** O frontend exibe status de canal misto/desatualizado durante a verificação.

10. **MoviePlayerScreen não cancela requisições em flight ao trocar de episódio** (`frontend/lib/features/live/movie_player_screen.dart`)
    - **O que é:** `_load()` e `_tryExtract()` são chamados sem cancelar requisições HTTP anteriores quando o usuário troca rápido de episódio.
    - **Problema:** Respostas fora de ordem podem sobrescrever estado do episódio atual com dados de um episódio anterior.
    - **Fix:** Usar um `CancelToken` ou flag de "request in flight" para descartar respostas antigas ao iniciar uma nova carga.
    - **Se pular:** Troca rápida de episódio exibe dados/vídeo do episódio errado.

11. **URLs do Pobreflix hardcoded** (`backend/index.js:4-5`)
    - **O que é:** `POBRE` e `POBRE_TLDS` são domínios fixos do Pobreflix.
    - **Problema:** Quando o Pobreflix muda de domínio (comum em sites de streaming pirata), o app quebra totalmente até atualização manual do código.
    - **Fix:** Tornar os domínios configuráveis (variável de ambiente ou arquivo de config) com fallback para lista atual.
    - **Se pular:** App fica inutilizável assim que o Pobreflix mudar de domínio.

12. **`start.bat` não verifica existência do Python** (`start.bat:20`)
    - **O que é:** A linha `start "IPTV Web" cmd /k "cd /d ""%~dp0"" && python spa_server.py"` tenta rodar Python sem verificar se está instalado.
    - **Problema:** Se Python não estiver no PATH, o servidor web SPA não sobe e o frontend não carrega.
    - **Fix:** Adicionar verificação de existência do Python (similar à feita para o `bun`) com mensagem de erro clara.
    - **Se pular:** Usuário sem Python não consegue rodar o frontend web.

---

## Nice to have

13. **URL encoding reimplementado manualmente no Rust** (`backend/src/main.rs:147-160`)
    - **O que é:** Função `urlencoding` escrita à mão em vez de usar a crate `url` já declarada em `Cargo.toml`.
    - **Problema:** Código desnecessário que pode ter casos de borda incorretos (ex.: caracteres Unicode, espaços).
    - **Fix:** Usar `url::form_urlencoded::byte_serialize` ou a crate `urlencoding`.
    - **Se pular:** Pequeno risco de URLs malformadas no proxy Rust.

14. **LogoImage web não usa cache de rede** (`frontend/lib/widgets/logo_image_web.dart` vs `logo_image_stub.dart`)
    - **O que é:** No web, `LogoImage` carrega imagem direto via `HtmlElementView`; no stub (não-web) usa `CachedNetworkImage`.
    - **Problema:** Logos recarregam do servidor a cada navegação no web, desperdiçando banda e tornando a UI mais lenta.
    - **Fix:** Usar `cached_network_image` também no web ou adicionar cache simples de imagem.
    - **Se pular:** Uso desnecessário de banda e carregamento mais lento de logos no web.

15. **`extractVideo` falha silenciosamente para URLs não-mxdrop** (`backend/index.js:339-343`)
    - **O que é:** Se a URL do embed não contém "mxdrop", retorna `directUrl: null` sem explicação.
    - **Problema:** O usuário não sabe por que o vídeo não carregou; sem diferenciar "sem servidor disponível" de "erro de extração".
    - **Fix:** Retornar campo `error` ou `reason` na resposta JSON quando não houver servidor compatível.
    - **Se pular:** Usuário fica sem feedback quando nenhum servidor de vídeo está disponível.

16. **Cache de M3U não invalida quando canais ficam offline** (`backend/index.js:230-255`)
    - **O que é:** O M3U é cacheado por 10 minutos independentemente do status dos canais.
    - **Problema:** Canais que saem do ar permanecem listados como disponíveis por até 10 minutos.
    - **Fix:** Reduzir TTL do cache ou adicionar parâmetro `?refresh=1` para forçar recarregamento.
    - **Se pular:** Usuário tenta assistir canais que já estão offline.

17. **Favoritos e downloads armazenados sem criptografia** (`frontend/lib/providers.dart`, `channel_repository.dart`)
    - **O que é:** `SharedPreferences` armazena listas de IDs de favoritos/downloads em texto claro no dispositivo.
    - **Problema:** Qualquer app com acesso ao armazenamento pode ler as preferências do usuário (não é dado sensível, mas é padrão de segurança fraco).
    - **Fix:** Opcional — criptografar ou ofuscar se houver dados sensíveis; para IDs de conteúdo, aceitável como está.
    - **Se pular:** Baixo risco; dados não são sensíveis.

---

Verdict: Precisa corrigir os 6 itens de "Must fix" antes de qualquer uso em produção; especialmente o `eval()` (RCE) e o proxy aberto (SSRF).

Lean: -150 linhas, -1 dependência possível (remover backend Rust duplicado).

Not checked: Não foi possível executar `flutter analyze`, `bun test` ou `cargo test` (ambientes Flutter/Bun/Rust não confirmados neste ambiente). A pasta `target/` do Rust e `build/` do Flutter são artefatos de build não revisados em detalhe. O arquivo `backend/backend.log` não foi lido.