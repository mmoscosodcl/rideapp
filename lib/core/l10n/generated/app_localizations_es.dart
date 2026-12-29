// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'rideapp';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonLoading => 'Cargando...';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonCopied => 'Copiado al portapapeles';

  @override
  String get commonAdd => 'Agregar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get workspaceTitle => 'Espacios de Trabajo';

  @override
  String get workspacePlaceholderSubtitle =>
      'Espacios personales, familiares y grupales.';

  @override
  String get workspaceCreateAction => 'Nuevo Espacio';

  @override
  String get workspaceCreateTitle => 'Crear Espacio de Trabajo';

  @override
  String get workspaceNameLabel => 'Nombre del Espacio';

  @override
  String get workspaceNameError => 'Ingresa un nombre';

  @override
  String get workspaceTypeLabel => 'Tipo de Espacio';

  @override
  String get workspaceTypePersonal => 'Personal';

  @override
  String get workspaceTypeFamily => 'Familiar';

  @override
  String get workspaceTypeGroup => 'Grupal';

  @override
  String get workspaceActiveBadge => 'Activo';

  @override
  String get workspaceMembersTab => 'Miembros';

  @override
  String get workspaceInvitesTab => 'Invitaciones';

  @override
  String get workspaceSettingsTab => 'Ajustes';

  @override
  String get workspaceOnlineNow => 'En línea';

  @override
  String get workspaceInviteMember => 'Invitar Miembro';

  @override
  String get workspaceInviteEmailOptional => 'Correo (opcional)';

  @override
  String get workspaceInviteRoleLabel => 'Rol';

  @override
  String get workspaceInviteGenerate => 'Generar QR de Invitación';

  @override
  String get workspaceInviteQrTitle => 'Código QR de Invitación';

  @override
  String get workspaceInviteScanHint =>
      'Escanea este código QR o comparte el enlace para unirte.';

  @override
  String get workspaceInviteLinkLabel => 'Enlace Directo';

  @override
  String get workspaceInviteTokenLabel => 'Token de Invitación';

  @override
  String get workspaceInviteAcceptTitle => 'Unirse al Espacio';

  @override
  String get workspaceInviteAcceptButton => 'Aceptar Invitación';

  @override
  String get workspaceSoftDeleteAction => 'Archivar Espacio';

  @override
  String get workspaceSoftDeleteConfirm =>
      '¿Archivar este espacio? Los datos se conservan con borrado lógico para auditoría.';

  @override
  String get workspaceRoleOwner => 'Propietario';

  @override
  String get workspaceRoleAdmin => 'Administrador';

  @override
  String get workspaceRoleEditor => 'Editor';

  @override
  String get workspaceRoleViewer => 'Lector';

  @override
  String get workspaceEmptyState =>
      'Aún no hay espacios. Crea tu primer espacio para comenzar.';

  @override
  String get socialCommunityTitle => 'Comunidad de Riders';

  @override
  String get socialFollow => 'Seguir';

  @override
  String get socialFollowingButton => 'Siguiendo';

  @override
  String get socialNoRidersYet => 'Aún no hay otros riders disponibles.';

  @override
  String get notesTitle => 'Notas';

  @override
  String get notesSearchPlaceholder => 'Buscar notas, etiquetas o listas...';

  @override
  String get notesNewAction => 'Nueva Nota';

  @override
  String get notesCreateTitle => 'Nueva Nota';

  @override
  String get notesEditTitle => 'Editar Nota';

  @override
  String get notesTitleLabel => 'Título';

  @override
  String get notesContentLabel => 'Escribe una nota en markdown...';

  @override
  String get notesModeText => 'Texto';

  @override
  String get notesModeChecklist => 'Lista de tareas';

  @override
  String get notesChecklistAddHint => 'Agregar tarea...';

  @override
  String get notesPinnedSection => 'Fijadas';

  @override
  String get notesOthersSection => 'Otras';

  @override
  String get notesArchivedFilter => 'Archivadas';

  @override
  String get notesActiveFilter => 'Activas';

  @override
  String get notesAllTags => 'Todas';

  @override
  String get notesTagHint => 'Agregar etiqueta';

  @override
  String get notesColorLabel => 'Color';

  @override
  String get notesReminderLabel => 'Recordatorio';

  @override
  String get notesReminderNone => 'Sin recordatorio';

  @override
  String get notesReminderClear => 'Quitar recordatorio';

  @override
  String get notesMoveWorkspace => 'Mover a Espacio';

  @override
  String get notesMovedSuccess => 'Nota movida al espacio destino.';

  @override
  String get notesSoftDeleteConfirm =>
      '¿Eliminar lógicamente esta nota? Se ocultará y quedará en auditoría.';

  @override
  String get notesEmptyState =>
      'Aún no hay notas en este espacio. Toca Nueva Nota para crear una.';

  @override
  String get notesPinTooltip => 'Fijar nota';

  @override
  String get notesArchiveTooltip => 'Archivar nota';

  @override
  String get voiceListening => 'Escuchando... hable ahora';

  @override
  String get voiceStartTooltip => 'Voz a texto';

  @override
  String get voiceStopTooltip => 'Detener dictado';

  @override
  String get voicePrivacyHint =>
      'El audio se transcribe en el dispositivo y se borra al instante.';

  @override
  String get voiceUnavailable =>
      'El reconocimiento de voz no está disponible en este dispositivo.';

  @override
  String get syncStatusOnline => 'Sincronizado';

  @override
  String get syncStatusOffline => 'Sin conexión';

  @override
  String syncPendingCount(int count) {
    return '$count en cola';
  }

  @override
  String get budgetsLedgerTitle => 'Gastos y Balances';

  @override
  String get budgetsTabOverview => 'Presupuestos';

  @override
  String get budgetsTabExpenses => 'Gastos';

  @override
  String get budgetsTabBalances => 'Balances';

  @override
  String get budgetsSetCapAction => 'Definir Presupuesto';

  @override
  String get budgetsMonthlyCapLabel => 'Tope Mensual';

  @override
  String get budgetsThresholdLabel => 'Alerta (%)';

  @override
  String get budgetsGlobalLabel => 'Todas las Categorías (Global)';

  @override
  String get budgetsCategoryLabel => 'Categoría';

  @override
  String get budgetsWarningNearLimit => 'Cerca del límite (≥ 85%)';

  @override
  String get budgetsAlertExceeded => '¡Presupuesto excedido!';

  @override
  String get budgetsEmptyState =>
      'Aún no hay presupuestos mensuales configurados.';

  @override
  String get expensesAddAction => 'Registrar Gasto';

  @override
  String get expensesCreateTitle => 'Registrar Gasto Dividido';

  @override
  String get expensesDescriptionLabel => 'Descripción';

  @override
  String get expensesDescriptionError => 'Ingresa una descripción';

  @override
  String get expensesAmountLabel => 'Monto';

  @override
  String get expensesAmountError => 'Ingresa un monto positivo';

  @override
  String get expensesCurrencyLabel => 'Moneda';

  @override
  String get expensesExchangeRateLabel => 'Tipo de Cambio';

  @override
  String get expensesBaseEquivalent => 'Total en moneda base';

  @override
  String get expensesPaidByLabel => 'Pagado por';

  @override
  String get expensesSplitTypeLabel => 'División';

  @override
  String get expensesSplitEqual => 'Igual';

  @override
  String get expensesSplitExact => 'Exacto';

  @override
  String get expensesSplitPercentage => 'Porcentaje';

  @override
  String get expensesSplitShares => 'Cuotas';

  @override
  String get expensesEmptyState =>
      'Aún no hay gastos registrados en este espacio.';

  @override
  String get balancesSimplifiedTitle => 'Deudas Simplificadas';

  @override
  String get balancesAllSettled => '¡Todos los balances están al día!';

  @override
  String get balancesOwes => 'debe a';

  @override
  String get balancesSettlementHistory => 'Historial de Liquidaciones';

  @override
  String get debtSettlementAction => 'Liquidar Deuda';

  @override
  String get settlementRecordedMessage =>
      'Liquidación registrada en Cloud Firestore.';

  @override
  String get settlementNoteLabel => 'Nota de pago (opcional)';

  @override
  String get settlementAmountLabel => 'Monto a Liquidar';

  @override
  String get scoreCardTitle => 'Puntuación y Reseña';

  @override
  String get shareCardAction => 'Compartir Tarjeta';

  @override
  String get scoresFeedTitle => 'Puntuaciones y Reseñas';

  @override
  String get scoresTabWorkspace => 'Espacio';

  @override
  String get scoresTabPublic => 'Feed Público';

  @override
  String get scoresCreateAction => 'Nueva Reseña';

  @override
  String get scoresCreateTitle => 'Crear Puntuación y Reseña';

  @override
  String get scoresTitleLabel => 'Título de Ruta / Lugar';

  @override
  String get scoresTitleError => 'Ingresa un título para la puntuación';

  @override
  String get scoresReviewLabel => 'Notas de reseña (opcional)';

  @override
  String get scoresOverallLabel => 'Puntaje General';

  @override
  String get scoresRubricTitle => 'Rúbrica Ponderada (1.0 - 10.0)';

  @override
  String get scoresWeightLabel => 'Peso';

  @override
  String get scoresVisibilityLabel => 'Visibilidad';

  @override
  String get scoresVisibilityPrivate => 'Privado';

  @override
  String get scoresVisibilityGroup => 'Grupo';

  @override
  String get scoresVisibilityPublic => 'Público';

  @override
  String get scoresAttachPhotoAction => 'Capturar / Adjuntar Foto GPS';

  @override
  String get scoresPhotoAttachedLabel => 'Foto GPS Adjunta';

  @override
  String get scoresEmptyWorkspace => 'Aún no hay puntuaciones en este espacio.';

  @override
  String get scoresEmptyPublic => 'Aún no hay puntuaciones públicas.';

  @override
  String get scoresCopyMarkdownAction => 'Copiar Markdown';

  @override
  String get scoresMarkdownCopied => 'Markdown copiado al portapapeles.';

  @override
  String get scoresSharePngAction => 'Compartir Tarjeta PNG';

  @override
  String get scoresOpenPublicLinkAction => 'Vista Pública';

  @override
  String get scoresPublicLandingTitle => 'Tarjeta Pública';

  @override
  String get scoresSavedMessage => 'Puntuación guardada en Cloud Firestore.';

  @override
  String get scoresNotFoundMessage =>
      'Puntuación no encontrada o no disponible públicamente.';

  @override
  String get privacyExact => 'Ubicación Exacta';

  @override
  String get privacyCityOnly => 'Solo Ciudad';

  @override
  String get privacyStripped => 'Sin Datos de Ubicación';

  @override
  String get mediaGpsTitle => 'Estudio Cámara y GPS';

  @override
  String get mediaCaptureCamera => 'Cámara';

  @override
  String get mediaCaptureGallery => 'Galería';

  @override
  String get mediaCaptureSample => 'Foto de Muestra';

  @override
  String get mediaGpsPrivacyLabel => 'Nivel de Privacidad GPS';

  @override
  String get mediaGpsMetadataTitle => 'Vista Previa de Metadatos Espaciales';

  @override
  String get mediaGpsCoordinatesLabel => 'Coordenadas';

  @override
  String get mediaGpsGeohashLabel => 'Geohash';

  @override
  String get mediaGpsAddressLabel => 'Dirección';

  @override
  String get mediaGpsAltitudeAccuracyLabel => 'Altitud / Precisión';

  @override
  String get mediaGpsRedactedValue => 'Oculto';

  @override
  String get mediaGpsSaveDualAction => 'Guardar Limpia + Marca de Agua';

  @override
  String get mediaGpsSavedLocalMessage =>
      'Copias limpia y con marca de agua guardadas localmente.';

  @override
  String get mediaGpsLocalLibraryTitle => 'Capturas Locales Guardadas';

  @override
  String get mediaGpsEmptyLibrary =>
      'Captura o carga una foto para inspeccionar la marca de agua GPS y la privacidad.';

  @override
  String get mediaGpsStorageModeLocal =>
      'Almacenamiento Local (Sin costo Spark)';

  @override
  String get attentionCenterTitle => 'Centro de Notificaciones';

  @override
  String get attentionFilterAll => 'Todo';

  @override
  String get attentionFilterBudgets => 'Gastos';

  @override
  String get attentionFilterNotes => 'Recordatorios';

  @override
  String get attentionFilterSocial => 'Social';

  @override
  String get attentionMarkAllRead => 'Marcar todo leído';

  @override
  String get attentionEmptyState =>
      '¡Estás al día! Aún no tienes notificaciones.';

  @override
  String attentionUnreadBadge(int count) {
    return '$count sin leer';
  }

  @override
  String get attentionSimulateAlert => 'Sincronizar Alertas';

  @override
  String get auditTrailTitle => 'Registro de Auditoría';

  @override
  String get auditTrailAction => 'Ver Auditoría';

  @override
  String get auditTrailSubtitle =>
      'Historial inmutable de cambios y eliminaciones lógicas';

  @override
  String get auditTrailEmptyState =>
      'Aún no hay registros de auditoría en este espacio.';

  @override
  String get auditTrailServerBadge => 'Ledger Servidor';

  @override
  String get auditTrailEmbeddedBadge => 'Auditoría Integrada';

  @override
  String get auditFilterAll => 'Todo';

  @override
  String get auditFilterNotes => 'Notas';

  @override
  String get auditFilterBudgets => 'Presupuestos';

  @override
  String get auditFilterExpenses => 'Gastos';

  @override
  String get auditFilterScores => 'Reseñas';

  @override
  String get auditOperationCreate => 'CREATE';

  @override
  String get auditOperationUpdate => 'UPDATE';

  @override
  String get auditOperationSoftDelete => 'SOFT_DELETE';

  @override
  String get authSignIn => 'Iniciar Sesión';

  @override
  String get authCreateAccount => 'Crear Cuenta';

  @override
  String get authSignInSubtitle => 'Inicia sesión con tu cuenta';

  @override
  String get authCreateAccountSubtitle =>
      'Crea tu cuenta para sincronizar espacios, notas y gastos';

  @override
  String get authFullNameLabel => 'Nombre Completo';

  @override
  String get authFullNameError => 'Ingresa tu nombre';

  @override
  String get authEmailLabel => 'Correo Electrónico';

  @override
  String get authEmailError => 'Ingresa un correo electrónico válido';

  @override
  String get authPasswordLabel => 'Contraseña';

  @override
  String get authPasswordError =>
      'La contraseña debe tener al menos 6 caracteres';

  @override
  String get authOr => 'O';

  @override
  String get authContinueWithGoogle => 'Continuar con Google';

  @override
  String get authContinueAsGuest => 'Continuar como Invitado';

  @override
  String get authSignOut => 'Cerrar Sesión';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileSettingsTab => 'Preferencias';

  @override
  String get profileSyncedFirestore => 'Sincronizado con Cloud Firestore';

  @override
  String get profileAuthSessionOnly => 'Sesión de invitado (sin sincronizar)';

  @override
  String get profileFollowing => 'Siguiendo';

  @override
  String get profileFollowers => 'Seguidores';

  @override
  String get profileLanguageLabel => 'Idioma';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String get profileLanguageSpanish => 'Español';

  @override
  String get profileBaseCurrencyLabel => 'Moneda Base';

  @override
  String get profileGpsPrivacyLabel => 'Privacidad GPS por Defecto';

  @override
  String get profilePreferencesSaved =>
      'Preferencias guardadas en Cloud Firestore.';

  @override
  String get scoresCategorySectionTitle => '¿Qué estás calificando?';

  @override
  String get scoresCategoryPlace => 'Lugar';

  @override
  String get scoresCategoryFood => 'Comida';

  @override
  String get scoresCategoryDrink => 'Bebida';

  @override
  String get scoresCategoryProduct => 'Producto';

  @override
  String get scoresCategoryBook => 'Libro';

  @override
  String get scoresCategoryOther => 'Otro';

  @override
  String get scoresCategoryAll => 'Todos';

  @override
  String get scoresCategoryNewChip => 'Nueva';

  @override
  String get scoresCategoryCreateTitle => 'Crear categoría de reseña';

  @override
  String get scoresCategoryNameLabel =>
      'Nombre de categoría (ej. Podcast, Café)';

  @override
  String get scoresCategoryNameError => 'Ingresa un nombre para la categoría.';

  @override
  String get scoresCategoryIconLabel => 'Ícono';

  @override
  String get scoresCategoryColorLabel => 'Color';

  @override
  String get scoresCategoryDefaultModeLabel =>
      'Tipo de calificación por defecto';

  @override
  String get scoresCategorySavedMessage =>
      'Categoría personalizada guardada en Cloud Firestore.';

  @override
  String get scoresModeLabel => 'Estilo de calificación';

  @override
  String get scoresModeRubric => 'Rúbrica';

  @override
  String get scoresModeLikert => 'Likert 1–5';

  @override
  String get scoresModeBinary => 'Me gusta / No';

  @override
  String get scoresLikertSectionTitle => '¿Cómo lo calificarías?';

  @override
  String get scoresLikert1 => 'Muy malo';

  @override
  String get scoresLikert2 => 'Regular';

  @override
  String get scoresLikert3 => 'Bueno';

  @override
  String get scoresLikert4 => 'Muy bueno';

  @override
  String get scoresLikert5 => 'Excelente';

  @override
  String get scoresBinarySectionTitle => 'Tu veredicto';

  @override
  String get scoresBinaryLike => 'Me gusta';

  @override
  String get scoresBinaryDislike => 'No me gusta';

  @override
  String get scoresBinaryLikedBadge => 'Me gustó';

  @override
  String get scoresBinaryDislikedBadge => 'No me gustó';

  @override
  String get scoresAddCriterionAction => 'Agregar criterio';

  @override
  String get scoresCriterionNameLabel =>
      'Nombre del criterio (ej. Ambiente, Precio)';

  @override
  String get scoresOptionalPhotoHint =>
      'Opcional — adjunta una foto o sello GPS';

  @override
  String get profileEditTitle => 'Editar Perfil';

  @override
  String get profileUpdatedMessage => 'Perfil actualizado en Cloud Firestore.';

  @override
  String get navWorkspaces => 'Espacios';

  @override
  String get navNotes => 'Notas';

  @override
  String get navBudgets => 'Gastos';

  @override
  String get navScores => 'Reseñas';

  @override
  String get navProfile => 'Perfil';

  @override
  String get moduleComingSoon => 'Programado para el próximo sprint';
}
