export type PetRarity = 'starter' | 'common' | 'uncommon' | 'rare';

export type PetCard = {
  id: string;
  name: string;
  animal: string;
  topic: string;
  image: string;
  rarity: PetRarity;
  blurb: string;
};

export const collection = {
  id: 'fauna-matematica-01',
  name: 'Fauna Matemática',
  theme: 'Matemática',
};

export const pets: PetCard[] = [
  {
    id: 'mobivara',
    name: 'Mobivara',
    animal: 'Capivara',
    topic: 'Fita de Möbius',
    image: '/pets/mobivara.png',
    rarity: 'starter',
    blurb: 'Dá uma volta inteira nas ideias e sempre volta com uma pergunta nova.',
  },
  {
    id: 'oncara',
    name: 'Onçara',
    animal: 'Onça-pintada',
    topic: 'Teoria dos grafos',
    image: '/pets/oncara.png',
    rarity: 'common',
    blurb: 'Enxerga pontes invisíveis e encontra o caminho mais elegante pela mata.',
  },
  {
    id: 'tartaruna',
    name: 'Tartaruna',
    animal: 'Tartaruga-da-amazônia',
    topic: 'Espiral logarítmica',
    image: '/pets/tartaruna.png',
    rarity: 'common',
    blurb: 'Vai sem pressa: toda curva bem pensada acaba levando a algum lugar.',
  },
  {
    id: 'caramelo',
    name: 'Caramelo',
    animal: 'Cachorro caramelo',
    topic: 'Simetria radial',
    image: '/pets/caramelo.png',
    rarity: 'common',
    blurb: 'Distribui alegria igualmente em todas as direções, sem exceção.',
  },
  {
    id: 'micolume',
    name: 'Micolume',
    animal: 'Mico-leão-dourado',
    topic: 'Fractais',
    image: '/pets/micolume.png',
    rarity: 'common',
    blurb: 'Em cada pequeno detalhe do seu pelo existe outra aventura inteira.',
  },
  {
    id: 'tucanto',
    name: 'Tucanto',
    animal: 'Tucano-toco',
    topic: 'Geometria esférica',
    image: '/pets/tucanto.png',
    rarity: 'common',
    blurb: 'Sabe que o caminho mais curto pode parecer curvo quando o mundo é redondo.',
  },
  {
    id: 'sabiare',
    name: 'Sabiaré',
    animal: 'Sabiá-laranjeira',
    topic: 'Ondas senoidais',
    image: '/pets/sabiare.png',
    rarity: 'uncommon',
    blurb: 'Afina manhãs e equações até tudo vibrar na frequência certa.',
  },
  {
    id: 'jacaracu',
    name: 'Jacaraçu',
    animal: 'Jacaré-açu',
    topic: 'Tesselações',
    image: '/pets/jacaracu.png',
    rarity: 'uncommon',
    blurb: 'Organiza escamas e segredos sem deixar nenhum espacinho vazio.',
  },
  {
    id: 'maracaja',
    name: 'Maracajá',
    animal: 'Gato-maracajá',
    topic: 'Aritmética modular',
    image: '/pets/maracaja.png',
    rarity: 'uncommon',
    blurb: 'Conta os saltos pela mata e recomeça exatamente na hora certa.',
  },
  {
    id: 'canastron',
    name: 'Canastron',
    animal: 'Tatu-canastra',
    topic: 'Poliedros',
    image: '/pets/canastron.png',
    rarity: 'rare',
    blurb: 'Carrega uma armadura de muitas faces e um coração geometricamente enorme.',
  },
  {
    id: 'serelepe',
    name: 'Serelepe',
    animal: 'Caxinguelê',
    topic: 'Sequência de Fibonacci',
    image: '/pets/serelepe.png',
    rarity: 'rare',
    blurb: 'Guarda sementes em espirais e sempre sabe qual será o próximo salto.',
  },
];

export const petById = Object.fromEntries(pets.map((pet) => [pet.id, pet])) as Record<string, PetCard>;
export const starterPet = petById.mobivara;
export const collectiblePets = pets.filter((pet) => pet.rarity !== 'starter');
export const commonAndUncommonPets = collectiblePets.filter((pet) => pet.rarity === 'common' || pet.rarity === 'uncommon');
export const rarePets = collectiblePets.filter((pet) => pet.rarity === 'rare');

export const rarityLabels: Record<PetRarity, string> = {
  starter: 'Inicial',
  common: 'Comum',
  uncommon: 'Incomum',
  rare: 'Rara',
};
