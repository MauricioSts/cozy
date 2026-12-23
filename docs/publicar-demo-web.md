# Publicar a demo web

A pasta pronta é `saida/web`. Não precisa de cabeçalhos especiais (exportada sem threads).

**itch.io:** compacte o conteúdo da pasta (o `index.html` tem que ficar na raiz do zip), crie um projeto do tipo HTML, envie o zip e marque "This file will be played in the browser". Tamanho sugerido: 1280 x 800, com botão de tela cheia.

**Vercel:** `cd saida/web && npx vercel deploy --prod`, ou arraste a pasta no painel. É site estático, sem build.

**Testar em casa:** o jogo não abre com duplo clique no `index.html`. Rode `python3 -m http.server 8000` dentro da pasta e abra http://localhost:8000.

Regerar: `godot --headless --path . --export-release Web saida/web/index.html`

Falta para a demo final: fase 2 e o botão para a página da Steam.
