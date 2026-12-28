# IPTV-FLUTTER-RUST

App IPTV Brasil construído com Flutter (Web + Android TV), com backend em Bun/Node e servidor SPA em Python. Agrega canais ao vivo, filmes, séries e guia EPG, com suporte a downloads e favoritos.

## ✨ Funcionalidades

- 📺 Canais ao vivo com player HLS (Web + Android TV)
- 🎬 Catálogo de filmes e séries
- 📖 Guia de programação (EPG)
- 🔍 Busca global
- ⭐ Favoritos e downloads
- 🖼️ Proxy de imagens e conteúdo
- 📱 Interface adaptada para TV (navegação por controle remoto)

## 🧱 Tecnologias

- **Frontend:** Flutter (Dart), Riverpod, GoRouter, media_kit, video_player
- **Backend:** Bun/Node.js (proxy IPTV + resolução de fontes)
- **Web:** Python SPA server (porta 8093)
- **Plataformas:** Web, Android TV

## 📁 Estrutura

```
IPTV-FLUTTER-RUST/
├── backend/          # Servidor Bun (proxy IPTV, porta 8787)
├── frontend/         # App Flutter (Web + Android)
├── spa_server.py     # Servidor SPA para build web
├── start.bat         # Inicialização no Windows
└── RELATORIO_AUDITORIA.md
```

## 🚀 Instalação e execução

### Pré-requisitos

- Flutter SDK ^3.5.0
- Bun (https://bun.sh)
- Python 3

### Backend

```bash
cd backend
bun install
bun index.js
```

O backend sobe na porta `8787`.

### Frontend (Web)

```bash
cd frontend
flutter pub get
flutter build web
cd ..
python spa_server.py
```

Acesse `http://127.0.0.1:8093`.

### Frontend (Android TV)

```bash
cd frontend
flutter pub get
flutter build apk
```

### Windows (atalho)

Execute `start.bat`, que inicia backend, servidor web e abre o navegador.

## 📸 Preview

![Preview](frontend/preview_movies.png)

## 📄 Licença

Uso pessoal/educacional. Sem licença definida.

## 👤 Autor

leandro-25
