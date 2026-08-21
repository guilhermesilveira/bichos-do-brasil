# Bichos do Brasil para macOS

Um único aplicativo de bichinho de tela inspirado no Neko. A Mobivara vem
instalada como personagem principal; outros animais chegam como arquivos
`.bichinho`. Ao abrir um desses arquivos, o aplicativo valida o atlas, guarda
uma cópia e troca imediatamente o único animal ativo.

O bichinho fica acima das janelas, segue o cursor a 75,4 pontos de distância e
é desenhado em 40 × 43,5 pontos dentro de uma janela de 53 × 52 pontos. Clicar
nele abre a janela do programa, com a inicialização automática ativada por
padrão e botões para fechar a janela ou parar o aplicativo. O símbolo `∞` na
barra de menus permite chamar (`⌘C`), fazer carinho (`⌘K`), abrir os ajustes
(`⌘,`), pausar (`⌘P`) e sair (`⌘Q`).

A janela também abre a página autenticada **Minha coleção**. A Mobivara é o
personagem inicial; os outros dez bichinhos da coleção Fauna Matemática são
obtidos em um booster diário. Cada booster revela duas cartas comuns ou
incomuns e uma rara, permite escolher apenas uma e nunca acumula duplicatas.

## Instalar localmente

Requer macOS 13 ou posterior. Compilar a partir do código também requer o
toolchain Swift 6.2.

```bash
./scripts/install-app.sh
```

Esse comando de desenvolvimento instala o aplicativo em
`~/Applications/Bichos do Brasil.app` e abre com a Mobivara. A distribuição
pública usa um instalador `.pkg`, que coloca o app em `/Applications`. Para
trocar pelo pacote local da Onçara, por exemplo:

```bash
open build/site-downloads/bichinhos/oncara.bichinho
```

O atlas escolhido fica em
`~/Library/Application Support/Bichos do Brasil/ActivePet.bichinho`.

## Gerar os downloads do site

```bash
./scripts/build-downloads.sh
```

Esse comando produz um instalador
`build/site-downloads/bichos-do-brasil-macos.pkg` e os 11 arquivos `.bichinho`
em `build/site-downloads/bichinhos/`. O site guarda esses arquivos no
armazenamento privado e só os entrega depois do login. Os pacotes de bichinho
contêm somente os atlas PNG renomeados; não carregam código executável.

## Validar

```bash
./scripts/verify-installed-app.sh
cd website && npm run build
```

O elenco, as espécies e os temas matemáticos estão em
`docs/fauna-roster.md`.
