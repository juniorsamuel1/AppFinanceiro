import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/category.dart';
import 'package:finance_app/presentation/services/alert_service.dart';
import 'package:finance_app/presentation/widgets/loading_overlay.dart';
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

  String _selectedType = 'expense';
  CategoryGroup? _selectedGroup;
  Category? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;
  
  bool _isRecurring = false;
  String? _selectedFrequency;
  final Map<String, String> _recurrenceOptions = {
    'monthly': 'Mensalmente',
    'weekly': 'Semanalmente',
  };

  @override
  void initState() {
    super.initState();
    _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate);
    
    ref.read(categoryGroupsProvider.future).then((groups) {
      if (mounted) {
        CategoryGroup? defaultGroup;
        if (groups.isNotEmpty) {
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
    if (!(_formKey.currentState?.validate() ?? false)) return;
    
    setState(() { _isSaving = true; });

    try {
      await ref.read(transactionRepositoryProvider).createTransaction(
            accountId: widget.accountId,
            categoryId: _selectedCategory?.id,
            type: _selectedType,
            title: _titleController.text,
            amount: double.parse(_amountController.text.replaceAll(',', '.')),
            date: _selectedDate,
          );
      
      ref.invalidate(allTransactionsProvider);
      
      // Fecha o dialog
      Navigator.pop(context, true);
      
      // Mostra toast de sucesso
      ToastNotification.show(
        context: context,
        message: 'Transação salva com sucesso!',
        type: AlertType.success,
      );

    } on PostgrestException catch (e) {
      setState(() { _isSaving = false; });
      
      await AlertService.error(
        context: context,
        title: 'Erro no banco de dados',
        message: e.message,
      );
    } catch (e) {
      setState(() { _isSaving = false; });
      
      await AlertService.error(
        context: context,
        title: 'Erro ao salvar',
        message: 'Ocorreu um erro inesperado. Tente novamente.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final categoryGroupsAsync = ref.watch(categoryGroupsProvider);

    return AlertDialog(
      title: const Text('Nova Transação'),
      content: LoadingOverlay(
        isLoading: _isSaving,
        message: 'Salvando...',
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tipo (Despesa / Receita)
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Despesa')),
                    ButtonSegment(value: 'income', label: Text('Receita')),
                  ],
                  selected: {_selectedType},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _selectedType = newSelection.first;
                      _selectedGroup = categoryGroupsAsync.valueOrNull?.firstWhere(
                        (g) => g.type == _selectedType,
                        orElse: () => null!,
                      );
                      _selectedCategory = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Título'),
                  validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _amountController,
                  decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => v!.isEmpty || double.tryParse(v.replaceAll(',', '.')) == null ? 'Valor inválido' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _dateController,
                  decoration: const InputDecoration(
                    labelText: 'Data',
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  readOnly: true,
                  onTap: () => _selectDate(context),
                ),
                const SizedBox(height: 16),

                // Gênero/Grupo
                categoryGroupsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Text('Erro ao carregar grupos: $e'),
                  data: (groups) {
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
                          _selectedCategory = null;
                        });
                      },
                      validator: (value) => value == null ? 'Obrigatório' : null,
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Espécie/Categoria
                categoriesAsync.when(
                  loading: () => const SizedBox(),
                  error: (e, s) => Text('Erro ao carregar espécies: $e'),
                  data: (categories) {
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

                // Recorrência
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Transação Recorrente?', style: TextStyle(fontWeight: FontWeight.w500)),
                    Switch(
                      value: _isRecurring,
                      onChanged: (value) {
                        setState(() {
                          _isRecurring = value;
                          if (!value) _selectedFrequency = null;
                          if (value && _selectedFrequency == null) {
                             _selectedFrequency = 'monthly';
                          }
                        });
                      },
                    ),
                  ],
                ),
                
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
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        LoadingButton(
          onPressed: _submitForm,
          isLoading: _isSaving,
          label: 'Salvar',
          icon: Icons.save,
        ),
      ],
    );
  }
}