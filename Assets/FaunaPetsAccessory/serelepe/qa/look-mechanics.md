# Serelepe look mechanics

Serelepe olha ao redor mantendo o corpo compacto, as patas e a base plantados. Os olhos lideram, seguidos por yaw ou pitch natural da cabeca; o focinho e as orelhas acompanham por um pequeno incremento. O peito, os quadris e as quatro patas nao giram, deslizam nem mudam de escala para simular direcao.

Os olhos sao globos fisicos: iris, pupila, brilho, esclera e palpebras mudam juntos dentro da abertura ocular. As palpebras podem estreitar ou abrir conforme o pitch, mas nunca recebem pupilas soltas, olhos substitutos ou uma segunda camada desenhada por cima.

A enorme cauda e anatomia rigida de identidade. Sua espiral de Fibonacci, handedness, numero de voltas, conexao ao corpo e faixa dourada grossa e continua permanecem invariaveis nas dezesseis direcoes. A raiz pode acompanhar a cabeca por um movimento minimo, mas a espiral nunca deforma, desenrola, espelha, gira como ponteiro, muda de escala ou vira efeito destacado.

Motion budget: cada passo de 22.5 graus avanca olhos, focinho, cabeca e orelhas por aproximadamente a mesma quantidade visual. Patas, base, escala corporal, baseline, raiz da cauda e geometria da espiral permanecem ancorados. Diagonais interpolam uniformemente as familias cardinais, sem reversoes.

- `000 up`: rosto amplamente frontal; focinho inclina e encurta em direcao ao topo da imagem, olhos e pupilas sobem, orelhas acompanham levemente e aparece um pouco mais da parte inferior do queixo.
- `090 screen-right`: nariz, focinho e olhos apontam inequivocamente para a borda direita; a bochecha esquerda fica mais visivel. Corpo e patas permanecem fixos.
- `180 down`: focinho inclina e encurta em direcao a borda inferior, pupilas descem e fica mais visivel o topo da testa e do focinho. Corpo e cauda continuam ancorados.
- `270 screen-left`: nariz, focinho e olhos apontam inequivocamente para a borda esquerda; a bochecha direita fica mais visivel. Corpo e patas permanecem fixos.

As direcoes `157.5 -> 180` e `337.5 -> 000` devem ser passos regulares do mesmo arco. Nao use rotacao, skew, inclinacao ou espelhamento do sprite inteiro; nao mova a cauda para provar o eixo. A direcao precisa continuar legivel em 192x208 e em 40-44 pt apenas pela cabeca, olhos, focinho e pequeno follow-through das orelhas.
