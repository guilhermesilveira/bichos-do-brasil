import Image from 'next/image';
import type { CSSProperties } from 'react';
import { chatGPTSignInPath, chatGPTSignOutPath, getChatGPTUser } from '@/app/chatgpt-auth';

const pets = [
  { id: 'mobivara', name: 'Mobivara', animal: 'Capivara', topic: 'Fita de Möbius', image: '/pets/mobivara.png', featured: true },
  { id: 'oncara', name: 'Onçara', animal: 'Onça-pintada', topic: 'Teoria dos grafos', image: '/pets/oncara.png' },
  { id: 'tartaruna', name: 'Tartaruna', animal: 'Tartaruga-da-amazônia', topic: 'Espiral logarítmica', image: '/pets/tartaruna.png' },
  { id: 'caramelo', name: 'Caramelo', animal: 'Cachorro caramelo', topic: 'Simetria radial', image: '/pets/caramelo.png' },
  { id: 'micolume', name: 'Micolume', animal: 'Mico-leão-dourado', topic: 'Fractais', image: '/pets/micolume.png' },
  { id: 'tucanto', name: 'Tucanto', animal: 'Tucano-toco', topic: 'Geometria esférica', image: '/pets/tucanto.png' },
  { id: 'sabiare', name: 'Sabiaré', animal: 'Sabiá-laranjeira', topic: 'Ondas senoidais', image: '/pets/sabiare.png' },
  { id: 'jacaracu', name: 'Jacaraçu', animal: 'Jacaré-açu', topic: 'Tesselações', image: '/pets/jacaracu.png' },
  { id: 'maracaja', name: 'Maracajá', animal: 'Gato-maracajá', topic: 'Aritmética modular', image: '/pets/maracaja.png' },
  { id: 'canastron', name: 'Canastron', animal: 'Tatu-canastra', topic: 'Poliedros', image: '/pets/canastron.png' },
  { id: 'serelepe', name: 'Serelepe', animal: 'Caxinguelê', topic: 'Sequência de Fibonacci', image: '/pets/serelepe.png' },
];

export const dynamic = 'force-dynamic';

export default async function Home() {
  const user = await getChatGPTUser();

  return (
    <main>
      <header className="site-header">
        <a className="brand" href="#inicio" aria-label="Bichos do Brasil, início">
          <span className="brand-mark" aria-hidden="true">∞</span>
          <span>Bichos do Brasil</span>
        </a>
        <div className="header-actions">
          <a className="header-link" href="#bichinhos">Conheça a turma</a>
          {user ? (
            <div className="account-actions">
              <span className="account-email">{user.email}</span>
              <a className="account-link" href={chatGPTSignOutPath('/')}>Sair</a>
            </div>
          ) : (
            <a className="account-link" href={chatGPTSignInPath('/')}>Entrar</a>
          )}
        </div>
      </header>

      <section className="hero" id="inicio">
        <div className="hero-copy">
          <p className="eyebrow">Um bichinho brasileiro na sua tela</p>
          <h1>A Mobivara segue o seu cursor.</h1>
          <p className="hero-description">
            Pequena, curiosa e com seus óculos de Möbius. Ela passeia pelas janelas,
            corre até o mouse e faz companhia sem atrapalhar.
          </p>
          <div className="hero-actions">
            {/* Download links use a full navigation so the browser receives the attachment response. */}
            {/* eslint-disable-next-line @next/next/no-html-link-for-pages */}
            <a className="button button-primary" href="/download/app">
              {user ? 'Baixar o instalador' : 'Entrar para baixar'}
              <span aria-hidden="true">↓</span>
            </a>
            <span className="system-note">Instalador para macOS 13+ em Macs Apple Silicon</span>
          </div>
          <p className="login-note">
            O site é público. O login com ChatGPT só é pedido no download para registrar quem baixou o aplicativo ou cada bichinho.
          </p>
        </div>

        <div className="hero-art" aria-label="Mobivara, uma capivara com óculos de Möbius">
          <div className="orbit orbit-one" />
          <div className="orbit orbit-two" />
          <span className="formula formula-one">∂</span>
          <span className="formula formula-two">π</span>
          <Image
            className="mobivara"
            src="/pets/mobivara.png"
            width={420}
            height={420}
            priority
            alt="Mobivara, capivara brasileira com óculos matemáticos"
          />
          <p className="size-note">40 × 43,5 pontos na sua tela</p>
        </div>
      </section>

      <section className="gallery-intro" id="bichinhos">
        <p className="eyebrow">Escolha seu companheiro</p>
        <h2>Instale uma vez. Troque quando quiser.</h2>
        <p>Abra um arquivo <strong>.bichinho</strong> e ele se torna o único animal do aplicativo.</p>
      </section>

      <section className="pet-gallery" aria-label="Bichinhos disponíveis">
        {pets.map((pet, index) => (
          <article className="pet-card" key={pet.id} style={{ '--card-index': index } as CSSProperties}>
            <div className="pet-card-art">
              {pet.featured && <span className="featured-badge">Bichinho principal</span>}
              <Image src={pet.image} width={360} height={360} alt={pet.name} />
            </div>
            <div className="pet-card-copy">
              <p className="pet-animal">{pet.animal}</p>
              <h3>{pet.name}</h3>
              <p className="math-topic"><span aria-hidden="true">∿</span> {pet.topic}</p>
              <a
                className="download-link"
                href={`/download/${pet.id}`}
                aria-label={`Baixar o arquivo da ${pet.name}`}
              >
                {user ? `Escolher ${pet.name}` : `Entrar e escolher ${pet.name}`}
                <span aria-hidden="true">↓</span>
              </a>
            </div>
          </article>
        ))}
      </section>

      <section className="how-it-works">
        <div className="how-copy">
          <p className="eyebrow">É simples assim</p>
          <h2>Um app. Toda a bicharada.</h2>
        </div>
        <ol className="steps">
          <li><span>1</span><p><strong>Baixe e instale o aplicativo uma vez.</strong> Ele já começa com a Mobivara.</p></li>
          <li><span>2</span><p><strong>Baixe</strong> qualquer arquivo com a extensão <code>.bichinho</code>.</p></li>
          <li><span>3</span><p><strong>Abra o arquivo.</strong> O aplicativo troca imediatamente para o animal escolhido.</p></li>
        </ol>
      </section>

      <footer>
        <span className="brand-mark" aria-hidden="true">∞</span>
        <p>Bichos do Brasil · fauna, matemática e companhia.</p>
        <a href="#inicio">Voltar ao começo ↑</a>
      </footer>
    </main>
  );
}
