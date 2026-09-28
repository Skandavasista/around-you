enum SelectedTab {
  general,
  alerts,
}

extension SelecteTabExtension on SelectedTab {
  bool get isGeneral {
    return this == SelectedTab.general;
  }

  bool get isAlerts {
    return this == SelectedTab.alerts;
  }
}

extension SecurityDepositPayEnumExt on SelectedTab {
  String get toText {
    return switch (this) {
      SelectedTab.general => 'GENERAL',
      SelectedTab.alerts => 'ALERT',
    };
  }
}
