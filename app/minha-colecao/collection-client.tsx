'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useMemo, useState, type CSSProperties } from 'react';
import type { BoosterView, CollectionSnapshot } from '@/app/collection-store';
import { collection, pets, rarityLabels, type PetCard } from '@/app/pet-catalog';

type Props = {
  userName: string;
  initialSnapshot: CollectionSnapshot;
  blockedPetName: string | null;
};

export default function CollectionClient({ userName, initialSnapshot, blockedPetName }: Props) {
  const [booster, setBooster] = useState<BoosterView | null>(initialSnapshot.booster);
  const [ownedIds, setOwnedIds] = useState(initialSnapshot.ownedPetIds);
  const [isOpening, setIsOpening] = useState(false);
  const [choosingPetId, setChoosingPetId] = useState<string | null>(null);
  const [activatingPetId, setActivatingPetId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [choiceMessage, setChoiceMessage] = useState<string | null>(null);
  const owned = useMemo(() => new Set(ownedIds), [ownedIds]);
  const previousBoosters = initialSnapshot.history.filter((item) => item.id !== booster?.id);

  async function openBooster() {
    setError(null);
    setIsOpening(true);
    const response = await fetch('/api/booster/open', { method: 'POST' });
    const payload = await response.json() as { booster?: BoosterView; error?: string };
    if (!response.ok || !payload.booster) {
      setError(payload.error ?? 'Não foi possível abrir o booster.');
      setIsOpening(false);
      return;
    }

    if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      await new Promise((resolve) => window.setTimeout(resolve, 900));
    }
    setBooster(payload.booster);
    setIsOpening(false);
  }

  async function chooseCard(pet: PetCard) {
    if (!booster || booster.chosenPetId) return;
    setError(null);
    setChoiceMessage(null);
    setChoosingPetId(pet.id);

    const response = await fetch('/api/booster/choose', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ boosterId: booster.id, petId: pet.id }),
    });
    const payload = await response.json() as {
      booster?: BoosterView;
      alreadyOwned?: boolean;
      launchUrl?: string;
      fallbackDownloadUrl?: string;
      error?: string;
    };

    if (!response.ok || !payload.booster || !payload.launchUrl || !payload.fallbackDownloadUrl) {
      setError(payload.error ?? 'Não foi possível escolher esta carta.');
      setChoosingPetId(null);
      return;
    }

    setBooster(payload.booster);
    setOwnedIds((current) => current.includes(pet.id) ? current : [...current, pet.id]);
    setChoiceMessage(
      payload.alreadyOwned
        ? `${pet.name} já era sua: nenhuma duplicata foi acumulada.`
        : `${pet.name} entrou para a sua coleção!`,
    );
    setChoosingPetId(null);
    openActivation(pet, payload.launchUrl);
  }

  async function activatePet(pet: PetCard) {
    setError(null);
    setActivatingPetId(pet.id);

    const response = await fetch('/api/activate/issue', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ petId: pet.id }),
    });
    const payload = await response.json() as { launchUrl?: string; error?: string };
    if (!response.ok || !payload.launchUrl) {
      setError(payload.error ?? 'Não foi possível abrir o aplicativo.');
      setActivatingPetId(null);
      return;
    }

    openActivation(pet, payload.launchUrl);
  }

  function openActivation(pet: PetCard, launchUrl: string) {
    setActivatingPetId(pet.id);
    setChoiceMessage(`Abrindo ${pet.name} no Bichos do Brasil… confirme a abertura se o macOS pedir.`);
    window.location.assign(launchUrl);
    window.setTimeout(() => setActivatingPetId(null), 1200);
  }

  return (
    <main className="collection-page">
      <header className="collection-header">
        <Link className="brand" href="/" aria-label="Bichos do Brasil, início">
          <span className="brand-mark" aria-hidden="true">∞</span>
          <span>Bichos do Brasil</span>
        </Link>
        <Link className="account-link" href="/">Ver site público</Link>
      </header>

      <section className="collection-title">
        <p className="eyebrow">Coleção 01 · {collection.theme}</p>
        <h1>Olá, {userName}. Esta é a sua {collection.name}.</h1>
        <p>Uma Mobivara desde o começo. Um booster por dia. Uma escolha por booster.</p>
        <div className="collection-progress" aria-label={`${owned.size} de ${pets.length} personagens encontrados`}>
          <span style={{ width: `${(owned.size / pets.length) * 100}%` }} />
        </div>
        <strong>{owned.size} de {pets.length} personagens encontrados</strong>
      </section>

      {blockedPetName && (
        <p className="collection-alert">
          {blockedPetName} ainda não está na sua coleção. Ela pode aparecer em um booster futuro.
        </p>
      )}

      <section className={`booster-stage ${isOpening ? 'is-opening' : ''}`} aria-live="polite">
        <div className="booster-heading">
          <div>
            <p className="eyebrow">Booster de hoje · {formatDate(initialSnapshot.today)}</p>
            <h2>{booster ? 'Suas três cartas apareceram' : 'Há um pacotinho esperando'}</h2>
          </div>
          <p>Escolha uma. As outras continuam reveladas, mas não entram na coleção.</p>
        </div>

        {!booster ? (
          <div className="sealed-booster-wrap">
            <button className="sealed-booster" type="button" onClick={openBooster} disabled={isOpening}>
              <span className="booster-spark" aria-hidden="true">✦</span>
              <span className="booster-infinity" aria-hidden="true">∞</span>
              <strong>{isOpening ? 'Abrindo…' : 'Abrir booster'}</strong>
              <small>2 comuns/incomuns + 1 rara</small>
            </button>
            {isOpening && <Confetti />}
          </div>
        ) : (
          <div className="booster-cards">
            <Confetti />
            {booster.cards.map((pet, index) => {
              const chosen = booster.chosenPetId === pet.id;
              const unavailable = Boolean(booster.chosenPetId && !chosen);
              return (
                <article
                  className={`trading-card rarity-${pet.rarity} ${chosen ? 'is-chosen' : ''} ${unavailable ? 'is-unavailable' : ''}`}
                  key={`${booster.id}-${pet.id}`}
                  style={{ '--reveal-index': index } as CSSProperties}
                >
                  <div className="card-foil" aria-hidden="true" />
                  <div className="card-topline">
                    <span>{rarityLabels[pet.rarity]}</span>
                    <span>#{String(pets.findIndex((item) => item.id === pet.id) + 1).padStart(2, '0')}</span>
                  </div>
                  <div className="card-art"><Image src={pet.image} width={300} height={300} alt={pet.name} /></div>
                  <div className="card-copy">
                    <p>{pet.animal}</p>
                    <h3>{pet.name}</h3>
                    <strong>{pet.topic}</strong>
                    <blockquote>{pet.blurb}</blockquote>
                  </div>
                  {!booster.chosenPetId ? (
                    <button type="button" onClick={() => chooseCard(pet)} disabled={Boolean(choosingPetId)}>
                      {choosingPetId === pet.id ? 'Escolhendo…' : owned.has(pet.id) ? 'Escolher e ativar novamente' : 'Escolher e ativar'}
                    </button>
                  ) : chosen ? (
                    <div className="pet-activation-actions">
                      <button type="button" onClick={() => activatePet(pet)} disabled={activatingPetId === pet.id}>
                        {activatingPetId === pet.id ? 'Abrindo…' : 'Abrir no Bichos do Brasil'}
                      </button>
                      <a href={`/download/${pet.id}`}>Baixar .bichinho</a>
                    </div>
                  ) : (
                    <span className="card-locked">Não escolhida neste booster</span>
                  )}
                </article>
              );
            })}
          </div>
        )}

        {error && <p className="booster-error">{error}</p>}
        {choiceMessage && <p className="booster-success">{choiceMessage}</p>}
        {booster?.chosenPetId && <p className="next-booster">Novo booster disponível amanhã, a partir de 00h em Brasília.</p>}
      </section>

      <section className="owned-section">
        <div className="owned-heading">
          <div><p className="eyebrow">Seu álbum</p><h2>Personagens disponíveis</h2></div>
          <p>Ative qualquer personagem diretamente no aplicativo. O arquivo .bichinho continua disponível como alternativa.</p>
        </div>
        <div className="owned-grid">
          {pets.map((pet) => {
            const isOwned = owned.has(pet.id);
            return (
              <article className={`album-card rarity-${pet.rarity} ${isOwned ? '' : 'is-locked'}`} key={pet.id}>
                <span className="album-rarity">{rarityLabels[pet.rarity]}</span>
                <Image src={pet.image} width={220} height={220} alt={isOwned ? pet.name : 'Personagem ainda bloqueado'} />
                <div><h3>{isOwned ? pet.name : '???'}</h3><p>{isOwned ? pet.topic : 'Ainda não encontrada'}</p></div>
                {isOwned ? (
                  <div className="album-activation-actions">
                    <button type="button" onClick={() => activatePet(pet)} disabled={activatingPetId === pet.id}>
                      {activatingPetId === pet.id ? 'Abrindo…' : 'Ativar no aplicativo'}
                    </button>
                    <a href={`/download/${pet.id}`}>Baixar .bichinho</a>
                  </div>
                ) : <span>Encontre em um booster</span>}
              </article>
            );
          })}
        </div>
      </section>

      {previousBoosters.length > 0 && (
        <section className="booster-history">
          <p className="eyebrow">Memória dos pacotinhos</p>
          <h2>Boosters anteriores</h2>
          <div className="history-list">
            {previousBoosters.map((past) => (
              <article key={past.id}>
                <strong>{formatDate(past.date)}</strong>
                <div>{past.cards.map((pet) => (
                  <span className={past.chosenPetId === pet.id ? 'was-chosen' : ''} key={pet.id}>
                    <Image src={pet.image} width={72} height={72} alt="" />{pet.name}
                  </span>
                ))}</div>
              </article>
            ))}
          </div>
        </section>
      )}
    </main>
  );
}

function Confetti() {
  return <div className="booster-confetti" aria-hidden="true">{Array.from({ length: 24 }, (_, index) => (
    <i key={index} style={{ '--particle': index } as CSSProperties} />
  ))}</div>;
}

function formatDate(value: string) {
  return new Intl.DateTimeFormat('pt-BR', { day: '2-digit', month: 'long' })
    .format(new Date(`${value}T12:00:00-03:00`));
}
