import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:isar/isar.dart';
import '../models/models.dart';

class GameMasterService {
  final Isar isar;
  late final GenerativeModel _model;

  // ⚠️ ATENÇÃO: Chave da API do Google Gemini
  static const String _apiKey = 'AIzaSyA3NswZ8AM3y1zq7r3XysCr0iTR998nHF8';

  GameMasterService(this.isar) {
    // Inicializa o modelo apenas se houver chave, ou deixa preparado
    _model = GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
  }

  // --- O ARQUITETO (Gera o plano inicial para HÁBITOS) ---
  Future<Map<String, dynamic>> generateQuestLine(String goalDescription) async {
    try {
      // PROMPT DE ENGENHARIA PARA O GM
      final prompt =
          '''
        Atue como um Game Master de RPG sábio e estrategista. 
        O jogador quer iniciar o seguinte objetivo/hábito na vida real: "$goalDescription".
        
        Crie um plano de ação gamificado.
        Retorne APENAS um JSON (sem markdown, sem texto extra) com esta estrutura:
        {
          "suggested_title": "Um nome épico para o hábito",
          "difficulty": "Normal", 
          "frequency": 1,
          "setup_missions": [
            {"title": "Missão preparatória 1 (ex: Comprar material)", "rank": "E"},
            {"title": "Missão preparatória 2", "rank": "D"}
          ],
          "recurring_mission": "O que fazer todo dia (ex: Estudar 20 min)",
          "trigger": "Qual o melhor gatilho? (ex: Após o café)"
        }
        
        Regras:
        - "difficulty" pode ser: Fácil, Normal, Hardcore.
        - "rank" pode ser: E, D, C, B, A, S, SS.
        - Seja prático e direto.
      ''';

      // CHAMADA REAL À IA (Descomente se tiver API Key)
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      if (response.text == null) return {};

      // Limpeza do JSON (caso venha com markdown)
      final jsonText = response.text!
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return json.decode(jsonText);
    } catch (e) {
      print("Erro no Oráculo (Hábitos): $e");
      // Fallback para Mock se der erro de quota ou internet
      return _mockPlanGenerator(goalDescription);
    }
  }

  // --- O ESTRATEGISTA (Gera o plano para METAS/GOALS) ---
  Future<Map<String, dynamic>> generateGoalPlan(String goalDescription) async {
    try {
      // PROMPT DE ENGENHARIA PARA METAS
      final prompt =
          '''
        Atue como um Game Master estrategista. O jogador tem uma META ÉPICA: "$goalDescription".
        Quebre isso em etapas cronológicas (Milestones).
        
        Retorne APENAS JSON:
        {
          "suggested_title": "Título Épico",
          "estimated_days_total": 30,
          "steps": [
            {"title": "Primeiro passo lógico", "days_from_now": 1, "rank": "C"},
            {"title": "Passo intermediário", "days_from_now": 15, "rank": "B"},
            {"title": "Passo final", "days_from_now": 28, "rank": "A"}
          ]
        }
      ''';

      // CHAMADA REAL À IA (Descomente se tiver API Key)
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      if (response.text == null) return {};

      final jsonText = response.text!
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return json.decode(jsonText);
    } catch (e) {
      print("Erro no Oráculo (Metas): $e");
      return _mockGoalGenerator(goalDescription);
    }
  }

  // --- O TÁTICO (Gamifica uma Missão Única) ---
  Future<Map<String, dynamic>> generateMissionPlan(
    String taskDescription,
  ) async {
    try {
      final prompt =
          '''
        Gamifique esta tarefa chata da vida real: "$taskDescription".
        Retorne JSON:
        {
          "suggested_title": "Nome épico para a tarefa (Ex: 'Matar Goblin da Louça')",
          "rank": "E, D, C, B, A, S or SS",
          "is_boss": true/false (Se for muito difícil/chato, é Boss),
          "estimated_xp": 10
        }
      ''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      if (response.text == null) return {};

      final jsonText = response.text!
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return json.decode(jsonText);
    } catch (e) {
      print("Erro no Oráculo (Missão): $e");
      // Fallback
      return {
        "suggested_title": "Quest: $taskDescription",
        "rank": "D",
        "is_boss": false,
        "estimated_xp": 10,
      };
    }
  }

  // --- O CRONOMETRISTA (Sugere Rotina/Horário) ---
  Future<Map<String, dynamic>> generateRoutinePlan(String routineIdea) async {
    try {
      final prompt =
          '''
        O usuário quer criar uma rotina: "$routineIdea".
        Qual o melhor horário e dias para isso para máxima produtividade?
        Retorne JSON:
        {
          "suggested_title": "Nome da Rotina",
          "best_time": "HH:MM" (Ex: 07:00),
          "days_indexes": [0, 1, 2, 3, 4] (0=Segunda, 6=Domingo)
        }
      ''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      if (response.text == null) return {};

      final jsonText = response.text!
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return json.decode(jsonText);
    } catch (e) {
      print("Erro no Oráculo (Rotina): $e");
      return {
        "suggested_title": routineIdea,
        "best_time": "08:00",
        "days_indexes": [0, 1, 2, 3, 4],
      };
    }
  }

  // --- O MERCADOR (Gera Itens para a Loja) ---
  Future<List<Map<String, dynamic>>> generateShopItems(String theme) async {
    try {
      final prompt =
          '''
        Crie 3 itens de RPG para vender numa loja, com o tema: "$theme".
        Preços em "Moedas de Cobre" (Cobre: 1-99, Prata: 100-9999, Ouro: 10000+).
        Seja criativo! Misture itens mágicos com utilidades da vida real se fizer sentido.
        
        Retorne JSON LIST:
        [
          {"title": "Nome do Item", "cost": 150, "icon": "🗡️", "description": "Efeito legal"},
          ...
        ]
      ''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      if (response.text == null) return [];

      final jsonText = response.text!
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final List<dynamic> list = json.decode(jsonText);
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      print("Erro no Oráculo (Shop): $e");
      return [
        {
          "title": "Poção de Foco",
          "cost": 50,
          "icon": "🧪",
          "description": "Melhora concentração por 1h",
        },
      ];
    }
  }

  // --- O CONSELHEIRO (Análise Financeira) ---
  Future<Map<String, dynamic>> consultFinancialAdvisor(
    Map<String, dynamic> financialData,
  ) async {
    try {
      final prompt =
          '''
        Atue como um Conselheiro Financeiro Místico de RPG.
        Analise os dados do jogador:
        - Renda: ${financialData['income']}
        - Gastos: ${financialData['expenses']} (Essencial: ${financialData['essential']} / Superfluo: ${financialData['non_essential']})
        - Investido: ${financialData['invested']}
        
        Dê 1 dica sábia (curta), sugira 1 missão de economia (com XP) e 1 sugestão de investimento (genérica).
        
        Retorne JSON:
        {
          "tip": "Frase de sabedoria financeira...",
          "mission": {"title": "Missão de Economia", "xp": 50, "rank": "C"},
          "investment_suggestion": "Foque em..."
        }
      ''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      if (response.text == null) return {};

      final jsonText = response.text!
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return json.decode(jsonText);
    } catch (e) {
      print("Erro no Oráculo (Financeiro): $e");
      return {
        "tip": "Guarde moedas para o inverno.",
        "mission": {"title": "Cortar 1 gasto supérfluo", "xp": 20, "rank": "D"},
        "investment_suggestion": "Comece com Tesouro Selic.",
      };
    }
  }

  // Simulação para você testar a UI agora mesmo (HÁBITOS)
  Map<String, dynamic> _mockPlanGenerator(String goal) {
    if (goal.toLowerCase().contains("ler") ||
        goal.toLowerCase().contains("livro")) {
      return {
        "suggested_title": "Protocolo Bibliotecário",
        "difficulty": "Fácil",
        "frequency": 1,
        "setup_missions": [
          {"title": "Escolher o livro na estante ou Amazon", "rank": "E"},
          {"title": "Definir um canto de leitura silencioso", "rank": "E"},
        ],
        "recurring_mission": "Ler 5 páginas",
        "trigger": "Antes de dormir",
      };
    } else {
      // Genérico
      return {
        "suggested_title": "Jornada: $goal",
        "difficulty": "Normal",
        "frequency": 1,
        "setup_missions": [
          {"title": "Pesquisar como começar $goal", "rank": "E"},
          {"title": "Preparar o ambiente", "rank": "D"},
        ],
        "recurring_mission": "Praticar $goal por 15 min",
        "trigger": "Pela manhã",
      };
    }
  }

  // Simulação para Metas (GOALS)
  Map<String, dynamic> _mockGoalGenerator(String goal) {
    final lower = goal.toLowerCase();

    if (lower.contains("viaj") ||
        lower.contains("ir para") ||
        lower.contains("frança") ||
        lower.contains("japão")) {
      return {
        "suggested_title": "Expedição: $goal",
        "estimated_days_total": 90, // 3 meses
        "steps": [
          {
            "title": "Verificar validade do Passaporte",
            "days_from_now": 1,
            "rank": "D",
          },
          {
            "title": "Pesquisar preços de passagens",
            "days_from_now": 7,
            "rank": "C",
          },
          {
            "title": "Comprar Passagens Aéreas",
            "days_from_now": 30,
            "rank": "S",
          }, // Gasto alto = Rank alto
          {"title": "Reservar Hotel/Airbnb", "days_from_now": 45, "rank": "A"},
          {
            "title": "Comprar Moeda Estrangeira",
            "days_from_now": 60,
            "rank": "B",
          },
          {"title": "Fazer as Malas", "days_from_now": 89, "rank": "D"},
        ],
      };
    } else if (lower.contains("carro") || lower.contains("comprar")) {
      return {
        "suggested_title": "Conquista: Veículo Próprio",
        "estimated_days_total": 180,
        "steps": [
          {
            "title": "Definir orçamento máximo",
            "days_from_now": 1,
            "rank": "D",
          },
          {
            "title": "Pesquisar modelos na internet",
            "days_from_now": 5,
            "rank": "C",
          },
          {
            "title": "Visitar concessionárias",
            "days_from_now": 20,
            "rank": "B",
          },
          {"title": "Fechar negócio", "days_from_now": 30, "rank": "SS"},
        ],
      };
    } else {
      // Genérico
      return {
        "suggested_title": "Projeto: $goal",
        "estimated_days_total": 30,
        "steps": [
          {"title": "Planejamento inicial", "days_from_now": 1, "rank": "E"},
          {
            "title": "Execução da primeira fase",
            "days_from_now": 10,
            "rank": "C",
          },
          {"title": "Finalização", "days_from_now": 28, "rank": "A"},
        ],
      };
    }
  }
}
