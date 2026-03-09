# Monétisation Pro avec RevenueCat

RevenueCat gère la complexité du billing Play Store : abonnements, renouvellements, remboursements, restore purchases. Sans lui, c'est plusieurs semaines de travail.

---

## Le modèle Pro de Rookolab

```
Gratuit                          Pro (abonnement mensuel ou annuel)
──────────────────────           ──────────────────────────────────
✓ Lecture de notebooks           ✓ Tout ce qui est gratuit
✓ Édition Markdown + code        ✓ Exécution Python locale
✓ Google Drive (lecture)         ✓ Connexion kernel distant
✓ Fichiers locaux                ✓ Google Drive (écriture)
                                 ✓ GitHub sync
```

---

## Installer RevenueCat

```yaml
# pubspec.yaml
dependencies:
  purchases_flutter: ^6.0.0
```

### Créer les produits sur Play Console

Dans Play Console → Monétisation → Produits :

1. **Abonnements** → Créer
2. ID produit : `rookolab_pro_monthly`
3. Nom : "Rookolab Pro — mensuel"
4. Prix : 3,99€/mois
5. Période de facturation : 1 mois

Créer aussi `rookolab_pro_yearly` à 29,99€/an.

### Créer l'app sur dashboard.revenuecat.com

1. Nouveau projet → "Rookolab"
2. Ajouter Google Play Store
3. Entrer le package name : `com.rookolab`
4. Entrer la clé API Play Console (dans Play Console → Setup → API access)
5. Créer un "Entitlement" nommé `pro`
6. Lier `rookolab_pro_monthly` et `rookolab_pro_yearly` à cet entitlement

---

## Initialiser RevenueCat dans Flutter

```dart
// lib/main.dart
import 'package:purchases_flutter/purchases_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Purchases.configure(
    PurchasesConfiguration('ta_cle_api_revenuecat_android'),
  );

  runApp(ProviderScope(child: RookolabApp()));
}
```

---

## Le provider Pro

```dart
// lib/features/settings/pro_provider.dart

final proStatusProvider = FutureProvider<bool>((ref) async {
  final customerInfo = await Purchases.getCustomerInfo();
  return customerInfo.entitlements.active.containsKey('pro');
});

// Acheter le Pro
Future<bool> purchasePro(String productId) async {
  try {
    final offerings = await Purchases.getOfferings();
    final package = offerings.current?.availablePackages
        .firstWhere((p) => p.storeProduct.productIdentifier == productId);

    if (package == null) return false;

    final customerInfo = await Purchases.purchasePackage(package);
    return customerInfo.entitlements.active.containsKey('pro');
  } on PurchasesErrorCode catch (e) {
    if (e == PurchasesErrorCode.purchaseCancelledError) return false;
    rethrow;
  }
}

// Restaurer les achats (obligatoire selon les guidelines Play Store)
Future<bool> restorePurchases() async {
  final customerInfo = await Purchases.restorePurchases();
  return customerInfo.entitlements.active.containsKey('pro');
}
```

---

## Afficher le paywall

```dart
// lib/features/settings/pro_paywall.dart

class ProPaywall extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proStatus = ref.watch(proStatusProvider);

    return proStatus.when(
      data: (isPro) => isPro ? ProActiveScreen() : PaywallScreen(),
      loading: () => CircularProgressIndicator(),
      error: (_, __) => ErrorScreen(),
    );
  }
}

class PaywallScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header avec le logo Rookolab
          ProHeader(),

          // Liste des features Pro
          ProFeatureList(features: [
            ProFeature(
              icon: Icons.play_circle,
              color: AppColors.orange,
              title: 'Exécution Python locale',
              description: 'numpy, pandas, matplotlib inclus. Sans internet.',
            ),
            ProFeature(
              icon: Icons.cloud_sync,
              color: AppColors.blue,
              title: 'Kernel distant',
              description: 'Connectez votre JupyterHub ou Google Colab.',
            ),
            ProFeature(
              icon: Icons.code,
              color: AppColors.green,
              title: 'GitHub sync',
              description: 'Ouvrez et sauvegardez depuis vos repos.',
            ),
          ]),

          // Boutons d'achat
          PurchaseButton(
            label: 'Pro mensuel — 3,99€/mois',
            productId: 'rookolab_pro_monthly',
          ),
          PurchaseButton(
            label: 'Pro annuel — 29,99€/an',
            productId: 'rookolab_pro_yearly',
            badge: 'Économisez 37%',
          ),

          // Restore — obligatoire
          TextButton(
            onPressed: () => restorePurchases(),
            child: Text('Restaurer mes achats'),
          ),
        ],
      ),
    );
  }
}
```

---

## Vérifier le Pro dans les features

```dart
// Dans n'importe quel widget
class RunButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPro = ref.watch(proStatusProvider).value ?? false;

    return ElevatedButton(
      onPressed: isPro
          ? () => ref.read(notebookProvider.notifier).runActiveCell()
          : () => context.push('/settings/pro'), // → paywall
      child: Row(
        children: [
          Icon(Icons.play_arrow),
          Text('Run'),
          if (!isPro)
            ProBadge(),  // petit badge "Pro" sur le bouton
        ],
      ),
    );
  }
}
```

---

## Ce que RevenueCat gère pour nous

- Validation des reçus côté serveur (anti-fraude)
- Renouvellements automatiques
- Période d'essai gratuite si on veut en ajouter une
- Webhook pour notre backend si nécessaire
- Dashboard analytics : MRR, churn, LTV

À ~1% du revenu (gratuit jusqu'à 2500$/mois MRR), c'est le meilleur investissement de la stack.

---

Tu as maintenant tout le dossier `learn/`. Bonne lecture — et bienvenue dans le développement mobile.
