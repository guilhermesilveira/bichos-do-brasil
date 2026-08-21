import Image from 'next/image';
import type { CSSProperties } from 'react';
import { chatGPTSignInPath, chatGPTSignOutPath, getChatGPTUser } from '@/app/chatgpt-auth';
import { pets, rarityLabels } from '@/app/pet-catalog';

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
              <a className="account-link" href="/minha-colecao">Minha coleção</a>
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
            <a className="button button-collection" href="/minha-colecao">
              {user ? 'Abrir meu booster' : 'Entrar e ganhar booster'}
              <span aria-hidden="true">✦</span>
            </a>
            <span className="system-note">Instalador para macOS 13+ em Macs Apple Silicon</span>
          </div>
          <p className="login-note">
            O site é público. Sua conta guarda a coleção, o booster diário e os personagens que você já pode baixar.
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
        <p className="eyebrow">Coleção 01 · Fauna Matemática</p>
        <h2>Dez encontros para colecionar.</h2>
        <p>A Mobivara já é sua. Abra um booster por dia e escolha uma das três cartas reveladas.</p>
      </section>

      <section className="pet-gallery" aria-label="Bichinhos disponíveis">
        {pets.map((pet, index) => (
          <article className="pet-card" key={pet.id} style={{ '--card-index': index } as CSSProperties}>
            <div className="pet-card-art">
              <span className={`featured-badge rarity-badge-${pet.rarity}`}>
                {rarityLabels[pet.rarity]}
              </span>
              <Image src={pet.image} width={360} height={360} alt={pet.name} />
            </div>
            <div className="pet-card-copy">
              <p className="pet-animal">{pet.animal}</p>
              <h3>{pet.name}</h3>
              <p className="math-topic"><span aria-hidden="true">∿</span> {pet.topic}</p>
              <a
                className="download-link"
                href={pet.rarity === 'starter' ? `/download/${pet.id}` : '/minha-colecao'}
                aria-label={pet.rarity === 'starter' ? `Baixar o arquivo da ${pet.name}` : `Ver ${pet.name} na coleção`}
              >
                {pet.rarity === 'starter' ? `Baixar ${pet.name}` : 'Encontrar em um booster'}
                <span aria-hidden="true">{pet.rarity === 'starter' ? '↓' : '✦'}</span>
              </a>
            </div>
          </article>
        ))}
      </section>

      <section className="how-it-works">
        <div className="how-copy">
          <p className="eyebrow">É simples assim</p>
          <h2>Um app. Uma coleção que cresce.</h2>
        </div>
        <ol className="steps">
          <li><span>1</span><p><strong>Baixe e instale o aplicativo uma vez.</strong> Ele já começa com a Mobivara.</p></li>
          <li><span>2</span><p><strong>Abra um booster por dia.</strong> Ele sempre traz duas cartas comuns ou incomuns e uma rara.</p></li>
          <li><span>3</span><p><strong>Escolha uma carta.</strong> Confirme “Abrir Bichos do Brasil” e o aplicativo ativa seu novo companheiro. O arquivo <code>.bichinho</code> continua disponível como alternativa.</p></li>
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
