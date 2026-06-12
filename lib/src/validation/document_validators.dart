/// Validadores puros de documentos brasileiros.
/// Espelham `CampaignLeadValueValidatorService` (backend) — divergência é bug.
library;

final RegExp _platePattern = RegExp(r'^[A-Z]{3}-?\d[A-Z0-9]\d{2}$', caseSensitive: false);

String onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

bool isValidCpf(String raw) {
  final digits = onlyDigits(raw);
  if (digits.length != 11) return false;
  if (RegExp(r'^(\d)\1{10}$').hasMatch(digits)) return false;

  int calcDigit(String slice, int weightStart) {
    var sum = 0;
    for (var i = 0; i < slice.length; i++) {
      sum += int.parse(slice[i]) * (weightStart - i);
    }
    final mod = (sum * 10) % 11;
    return mod == 10 ? 0 : mod;
  }

  final d1 = calcDigit(digits.substring(0, 9), 10);
  final d2 = calcDigit(digits.substring(0, 10), 11);

  return d1 == int.parse(digits[9]) && d2 == int.parse(digits[10]);
}

bool isValidCnpj(String raw) {
  final digits = onlyDigits(raw);
  if (digits.length != 14) return false;
  if (RegExp(r'^(\d)\1{13}$').hasMatch(digits)) return false;

  int calcDigit(String slice) {
    final weights = slice.length == 12
        ? [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]
        : [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    var sum = 0;
    for (var i = 0; i < slice.length; i++) {
      sum += int.parse(slice[i]) * weights[i];
    }
    final mod = sum % 11;
    return mod < 2 ? 0 : 11 - mod;
  }

  final d1 = calcDigit(digits.substring(0, 12));
  final d2 = calcDigit(digits.substring(0, 13));

  return d1 == int.parse(digits[12]) && d2 == int.parse(digits[13]);
}

/// Placa antiga (ABC-1234) e Mercosul (ABC1D23).
bool isValidPlate(String raw) => _platePattern.hasMatch(raw.trim());

/// RG: heurística de tamanho (5–14 dígitos) — formatos variam por estado.
bool isValidRg(String raw) {
  final digits = onlyDigits(raw);
  return digits.length >= 5 && digits.length <= 14;
}

/// CNH: 11 dígitos.
bool isValidCnh(String raw) => onlyDigits(raw).length == 11;
