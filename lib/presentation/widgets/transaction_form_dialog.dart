import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/category.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TransactionFormDialog extends ConsumerStatefulWidget {
  final String accountId;
  const TransactionFormDialog({super.key, required this.accountId});

  @override
  ConsumerState<TransactionFormDialog> createState() =>
      _TransactionFormDialogState();
}

class _TransactionFormDialogState extends ConsumerState<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();

  String _selectedType = 'expense'; // 'expense' ou 'income'
  CategoryGroup? _selectedGroup; // O NOVO GÊNERO/GRUPO
  Category? _selectedCategory; // A ESPÉCIE/SUBCATEGORIA
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;
  
  // --- NOVOS CAMPOS PARA RECORRÊNCIA ---
  bool _isRecurring = false;
  String? _selectedFrequency; // 'monthly' ou 'weekly'
  final Map<String, String> _recurrenceOptions = {
    'monthly': 'Mensalmente',
    'weekly': 'Semanalmente',
  };
  // ------------------------------------

  @override
  void initState() {
    super.initState();
    _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate);
    
    // Invalida o cache dos provedores de categoria na inicialização
    // para garantir que eles sejam recarregados com os dados do banco
    ref.read(categoryGroupsProvider.future).then((groups) {
      if (mounted) {
        // --- CORREÇÃO DO ERRO DE COMPILAÇÃO E LÓGICA DE FALLBACK ---
        CategoryGroup? defaultGroup;
        if (groups.isNotEmpty) {
          // Tenta pré-selecionar o grupo padrão. Se não encontrar,
          // retorna o primeiro item da lista para manter o tipo CategoryGroup
          defaultGroup = groups.firstWhere(
            (g) => g.type == _selectedType,
            orElse: () => groups.first,
          );
        }
        
        setState(() {
          _selectedGroup = defaultGroup;
        });
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      locale: const Locale('pt', 'BR'), 
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate);
      });
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState?.validate() ?? false) {
      
      // 1. Prepara o Recurrence Rule se for recorrente
      Map<String, dynamic>? recurrenceRule;
      if (_isRecurring && _selectedFrequency != null) {
        recurrenceRule = {
          'freq': _selectedFrequency,
          'interval': 1, // Por simplicidade, fixamos em 1
        };
      }
      
      setState(() { _isSaving = true; });

      try {
        // CORREÇÃO: TransacionRepository precisa ser atualizado para aceitar Recorrência
        // No momento, o repositório não tem parâmetros para is_recurring ou recurrence_rule.
        // Assumindo que você irá atualizar ITransactionRepository/TransactionRepository:
        
        // --- CHAMADA COM RECORRÊNCIA (Assumindo atualização do repositório) ---
        // await ref.read(transactionRepositoryProvider).createTransaction(
        //       accountId: widget.accountId,
        //       categoryId: _selectedCategory?.id,
        //       type: _selectedType,
        //       title: _titleController.text,
        //       amount: double.parse(_amountController.text.replaceAll(',', '.')),
        //       date: _selectedDate,
        //       isRecurring: _isRecurring,
        //       recurrenceRule: recurrenceRule,
        //     );

        // --- CHAMADA ATUAL (sem Recorrência no Repositório) ---
        await ref.read(transactionRepositoryProvider).createTransaction(
              accountId: widget.accountId,
              categoryId: _selectedCategory?.id,
              type: _selectedType,
              title: _titleController.text,
              amount: double.parse(_amountController.text.replaceAll(',', '.')),
              date: _selectedDate,
            );
        // ----------------------------------------------------------------------
        
        // **** CORREÇÃO FINAL DO BUG DE REFRESH ****
        // Invalidamos o provider de transações para que o Dashboard e o gráfico sejam atualizados.
        ref.invalidate(allTransactionsProvider);
        
        // Retorna TRUE para a tela que chamou (AccountDetailScreen) para que ela possa
        // fazer qualquer refresh adicional ou fechar a si mesma se necessário.
        Navigator.pop(context, true); 

      } on PostgrestException catch (e) {
        setState(() { _isSaving = false; });
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro de Banco de Dados: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      } catch (e) {
        setState(() { _isSaving = false; }); // Re-abilita o botão em caso de erro
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ouve os providers de categorias
    final categoriesAsync = ref.watch(categoriesProvider);
    final categoryGroupsAsync = ref.watch(categoryGroupsProvider);

    return AlertDialog(
      title: const Text('Nova Transação'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            // Removido mainAxisSize: MainAxisSize.min
            children: [
              // --- Tipo (Despesa / Receita) ---
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Despesa')),
                  ButtonSegment(value: 'income', label: Text('Receita')),
                ],
                selected: {_selectedType},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _selectedType = newSelection.first;
                    // Tenta encontrar o novo grupo padrão
                    _selectedGroup = categoryGroupsAsync.valueOrNull?.firstWhere(
                      (g) => g.type == _selectedType,
                      orElse: () => null!,
                    );
                    _selectedCategory = null; // Reseta a espécie ao mudar o tipo
                  });
                },
              ),
              const SizedBox(height: 16),
              
              // --- Título ---
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 16),

              // --- Valor ---
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => v!.isEmpty || double.tryParse(v.replaceAll(',', '.')) == null ? 'Valor inválido' : null,
              ),
              const SizedBox(height: 16),

              // --- Data (Com ativação do seletor) ---
              TextFormField(
                controller: _dateController,
                decoration: const InputDecoration(
                  labelText: 'Data',
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                readOnly: true,
                onTap: () => _selectDate(context), // <--- ATIVAÇÃO DA DATA
              ),
              const SizedBox(height: 16),

              // --- GÊNERO/GRUPO (Dropdown) ---
              categoryGroupsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Text('Erro ao carregar grupos: $e'),
                data: (groups) {
                  // Filtra grupos pelo tipo selecionado (despesa/receita)
                  final filteredGroups = groups
                      .where((g) => g.type == _selectedType)
                      .toList();
                      
                  return DropdownButtonFormField<CategoryGroup>(
                    value: _selectedGroup,
                    decoration: const InputDecoration(labelText: 'Gênero (Grupo)'),
                    hint: const Text('Selecione o Gênero'),
                    items: filteredGroups.map((group) {
                      return DropdownMenuItem(value: group, child: Text(group.name));
                    }).toList(),
                    onChanged: (value) {
                      setState(() { 
                        _selectedGroup = value;
                        _selectedCategory = null; // Reseta a espécie ao mudar o grupo
                      });
                    },
                    validator: (value) => value == null ? 'Obrigatório' : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              // --- ESPÉCIE/CATEGORIA (Dropdown - Filtrado) ---
              categoriesAsync.when(
                loading: () => const SizedBox(),
                error: (e, s) => Text('Erro ao carregar espécies: $e'),
                data: (categories) {
                  // Filtra espécies pelo grupo selecionado
                  final filteredCategories = categories
                      .where((c) => c.groupId == _selectedGroup?.id)
                      .toList();
                  
                  return DropdownButtonFormField<Category>(
                    value: _selectedCategory,
                    decoration: const InputDecoration(labelText: 'Espécie (Subcategoria)'),
                    hint: const Text('Selecione a Espécie'),
                    items: filteredCategories.map((cat) {
                      return DropdownMenuItem(value: cat, child: Text(cat.name));
                    }).toList(),
                    onChanged: (value) {
                      setState(() { _selectedCategory = value; });
                    },
                    validator: (value) => value == null ? 'Obrigatório' : null,
                  );
                },
              ),
              
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),

              // --- CONTROLE DE RECORRÊNCIA ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Transação Recorrente?', style: TextStyle(fontWeight: FontWeight.w500)),
                  Switch(
                    value: _isRecurring,
                    onChanged: (value) {
                      setState(() {
                        _isRecurring = value;
                        // Reseta a frequência se desligar
                        if (!value) _selectedFrequency = null; 
                        // Define padrão se ligar
                        if (value && _selectedFrequency == null) {
                           _selectedFrequency = 'monthly';
                        }
                      });
                    },
                  ),
                ],
              ),
              
              // --- SELETOR DE FREQUÊNCIA (Aparece apenas se for recorrente) ---
              if (_isRecurring)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: DropdownButtonFormField<String>(
                    value: _selectedFrequency,
                    decoration: const InputDecoration(labelText: 'Frequência'),
                    hint: const Text('Selecione a Frequência'),
                    items: _recurrenceOptions.entries.map((entry) {
                      return DropdownMenuItem(value: entry.key, child: Text(entry.value));
                    }).toList(),
                    onChanged: (value) {
                      setState(() { _selectedFrequency = value; });
                    },
                    validator: (value) => _isRecurring && value == null ? 'Campo obrigatório' : null,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false), // Retorna FALSE ao cancelar
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submitForm,
          child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Salvar'),
        ),
      ],
    );
  }
}