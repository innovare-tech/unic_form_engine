/// Motor de formulários dinâmicos das Campanhas UNIC.
///
/// Contrato JSON único (espelho do `ms-innv-unic-core`), validação pura
/// e renderizador tematizado — o mesmo motor roda no preview do wizard
/// (unic-frontend) e no totem (app-innv-unic-totem).
library;

export 'src/engine/form_engine_controller.dart';
export 'src/geo/brazil_geo.dart';
export 'src/lookup/cep_lookup.dart';
export 'src/model/form_models.dart';
export 'src/model/success_screen.dart';
export 'src/theme/form_engine_theme.dart';
export 'src/validation/document_validators.dart';
export 'src/validation/form_field_validator.dart';
export 'src/widgets/form_engine_renderer.dart';
export 'src/widgets/form_success_view.dart';
export 'src/widgets/mask_formatter.dart';
