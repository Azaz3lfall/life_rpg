import '../models/models.dart';

class PredefinedHabitTemplate {
  final String title;
  final String description;
  final HabitType type;
  final int frequencyPerDay;
  final List<bool> weekDays;

  const PredefinedHabitTemplate({
    required this.title,
    required this.description,
    this.type = HabitType.Build,
    this.frequencyPerDay = 1,
    this.weekDays = const [true, true, true, true, true, true, true],
  });
}

// Sequência 1: Napoleon Hill
final napoleonHillHabits = [
  const PredefinedHabitTemplate(
    title: "Sono Regular",
    description: "Defina horário fixo para dormir e acordar.",
  ),
  const PredefinedHabitTemplate(
    title: "Alimentação Real",
    description: "Foque em comida de verdade, evite processados.",
  ),
  const PredefinedHabitTemplate(
    title: "Manutenção do Ambiente",
    description: "15 min de organização pela manhã e à noite.",
  ),
  const PredefinedHabitTemplate(
    title: "Leitura Diária",
    description: "Ler pelo menos 10 páginas por dia.",
  ),
  const PredefinedHabitTemplate(
    title: "Movimento",
    description: "20 minutos de caminhada ou exercício leve.",
  ),
  const PredefinedHabitTemplate(
    title: "Detox Digital",
    description: "Horários fixos longe do celular.",
  ),
  const PredefinedHabitTemplate(
    title: "Eliminar Vícios",
    description: "Identifique e corte o que drena energia.",
    type: HabitType.Quit,
  ),
  const PredefinedHabitTemplate(
    title: "Networking Positivo",
    description: "Conectar-se com pessoas inspiradoras.",
  ),
  const PredefinedHabitTemplate(
    title: "Cumprir Promessas",
    description: "Executar o que disse que faria.",
  ),
  const PredefinedHabitTemplate(
    title: "Silêncio Diário",
    description: "Tempo sem distrações para pensar.",
  ),
];

// Sequência 2: Hábitos Mestres
final masterHabits = [
  const PredefinedHabitTemplate(
    title: "Água ao Acordar",
    description: "500ml de água logo cedo para o metabolismo.",
  ),
  const PredefinedHabitTemplate(
    title: "Treino de Força",
    description: "Musculação 2x por semana (Mínimo).",
    weekDays: [false, true, false, true, false, false, false], // Ex: Ter/Qui
  ),
  const PredefinedHabitTemplate(
    title: "Meditação",
    description: "10 minutos de meditação guiada.",
  ),
  const PredefinedHabitTemplate(
    title: "Sol e Natureza",
    description: "Passar tempo ao ar livre diariamente.",
  ),
  const PredefinedHabitTemplate(
    title: "Higiene do Sono",
    description: "Longe de telas 1h antes de dormir.",
  ),
];
