# 🛡️ Life RPG - Documentação do Projeto

O **Life RPG** é uma aplicação Flutter que gamifica a vida do usuário, transformando hábitos, finanças e metas em atributos de um personagem de RPG. O objetivo é subir de nível na vida real enquanto se diverte gerenciando seu "herói".

## 📂 Estrutura de Pastas

```
lib/
├── main.dart                  # Ponto de entrada. Inicializa BD (Isar), serviços e o App.
├── models/                    # Modelos de dados e Schemas do Isar (Banco de Dados Local).
│   ├── models.dart            # Definição de Player, Habit, Mission, Goal, Transaction, etc.
│   └── models.g.dart          # Arquivo gerado pelo build_runner (não editar).
├── screens/                   # Telas da aplicação.
│   ├── main_screen.dart       # Container principal com a BottomNavigationBar.
│   ├── dashboard_screen.dart  # "Códice" (Home). Mostra Missões do Dia e Status do herói.
│   ├── destiny_screen.dart    # "Destino". Abas para Hábitos e Metas.
│   ├── treasury_screen.dart   # "Tesouraria". Gestão Financeira gamificada.
│   ├── alarms_menu_screen.dart# "Nyx". Menu de alarmes.
│   ├── grimoire_screen.dart   # Diário/Anotações e registros.
│   ├── profile_screen.dart    # Edição de perfil e avatar.
│   └── ... (outras telas de criação/dialogs)
├── services/                  # Lógica de Negócio pura.
│   ├── habit_service.dart     # "Game Master". Gera missões diárias baseadas nos hábitos.
│   ├── alarm_service.dart     # Gerenciamento de alarmes e notificações.
│   └── ...
├── providers/                 # Gerenciamento de Estado (Riverpod).
│   ├── isar_provider.dart     # Fornece acesso ao banco de dados.
│   ├── player_provider.dart   # Controlador do Player e suas ações (completar missão, ganhar XP).
│   ├── financial_provider.dart# Diagnóstico financeiro e lógica monetária.
│   └── ...
└── widgets/                   # Componentes reutilizáveis de UI.
    ├── mission_card.dart      # Card visual de uma missão.
    ├── habit_card.dart        # Card visual de um hábito.
    └── ...
```

---

## 📱 Telas e Funcionalidades

### 1. Códice (Dashboard)
**Arquivo:** `lib/screens/dashboard_screen.dart`
*   **Função:** É o painel principal ("Quest Board").
*   **Hero Header:** Exibe o Avatar, Nível, XP (barra de progresso) e Carteira (Ouro/Prata/Cobre).
*   **Active Dungeon Banner:** Se houver uma Raid ativa, exibe um banner para retorno rápido ao "Focus Mode".
*   **Missões do Dia:** Lista as tarefas geradas para hoje. Permite marcar como concluídas.
*   **Ações:**
    *   Botão Flutuante (+): Adicionar novo Hábito, Missão Avulsa ou Criar Dungeon.
    *   Ícone Livro: Abre o **Grimório** (Diário).
    *   Ícone Refresh: Força o "Game Master" a verificar e gerar missões.
    *   Ícone Inventário: Abre a mochila do jogador (`InventoryScreen`).

### 2. Destino (Hábitos & Metas)
**Arquivo:** `lib/screens/destiny_screen.dart`
*   **Função:** Gerenciamento do planejamento de longo prazo.
*   **Abas:**
    *   **Hábitos:** Lista todos os hábitos recorrentes cadastrados (ex: "Ir à Academia"). Mostra frequência e permite edição.
    *   **Metas:** (Goals) Objetivos maiores e de longo prazo que podem ser quebrados em sub-missões.

### 3. Tesouraria (Gemas)
**Arquivo:** `lib/screens/treasury_screen.dart`
*   **Função:** Gestão financeira completa com visual de RPG.
*   **Status Financeiro:** Classifica o usuário em classes sociais gamificadas (ex: "Mendigo" a "Nobre") baseado no saldo e hábitos de consumo.
*   **Mapa do Dinheiro:** Categoriza gastos em Essenciais (Sobrevivência), Estilo de Vida e Investimentos.
*   **Missões Automáticas:** O sistema sugere missões financeiras (ex: "Controlar gastos supérfluos") se detectar problemas no orçamento.

### 4. Nyx (Alarmes/Sandman)
**Arquivo:** `lib/screens/alarms_menu_screen.dart`
*   **Função:** Gerenciamento do ciclo de sono e vigília.
*   **Icelos (Despertar):** Alarme matinal. Permite configurar hora, dias da semana e uso de QR Code (Chave Mestra) para forçar o despertar.
*   **Morpheus (Dormir):** Alarme noturno. Auxilia na higiene do sono.
*   **Sleep Aid:** Toca sons relaxantes (ex: Chuva, Fogueira) para ajudar a dormir.

### 5. Dungeons (Raids)
**Arquivo:** `lib/screens/active_dungeon_screen.dart`
*   **Função:** Modo Foco imersivo.
*   **Mecânica:** O usuário agrupa várias missões pendentes em uma "Dungeon".
*   **Rewards:** Completar a Dungeon garante XP Bônus e um Item (Drop) garantido para o Inventário.

### 6. Inventário
**Arquivo:** `lib/screens/inventory_screen.dart`
*   **Função:** Visualiza os itens ganhos (Drops) ao completar missões ou Dungeons.
*   **Itens:** Possuem raridade (Comum a Mítico) e valor de venda.

### 5. Grimório
**Arquivo:** `lib/screens/grimoire_screen.dart`
*   **Função:** Um diário para registros, anotações de áudio ou texto, servindo como "provas" de missões realizadas ou apenas histórico de jornada.

---

## 🛠️ Principais Arquivos e Lógica

### `lib/main.dart`
*   Inicializa o `Isar` (Banco de dados).
*   Verifica a integridade do `Player` (cria um novo se não existir, sanitiza dados corrompidos).
*   Chama o `HabitService` para rodar a lógica do dia ("Game Master") ao abrir o app.
*   Inicia o app com `Riverpod` (ProviderScope).

### `lib/models/models.dart`
*   Contém todas as classes do banco de dados (`@collection`).
*   **Player:** Guarda XP, Level, Dinheiro.
*   **Mission:** Uma tarefa específica de um dia. Pode vir de um Hábito.
*   **Habit:** A configuração de uma tarefa recorrente (dias da semana, dificuldade).
*   **Budget/Transaction:** Dados financeiros.
*   **MissionRank:** Enum que define a dificuldade (E a SS) e as recompensas de XP/Ouro.

### `lib/services/habit_service.dart`
*   O cérebro do sistema de quests.
*   O método `generateDailyMissions()` verifica quais hábitos estão ativos para o dia da semana atual e cria os objetos `Mission` correspondentes no banco de dados para serem exibidos no Dashboard.

### `lib/providers/*.dart`
*   Usam **Riverpod** para conectar o Banco de Dados à Tela.
*   Permitem que a UI reaja a mudanças (ex: ganhar XP atualiza a barra de progresso imediatamente sem precisar recarregar a tela).
