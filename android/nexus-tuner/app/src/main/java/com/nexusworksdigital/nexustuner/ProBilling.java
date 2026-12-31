package com.nexusworksdigital.nexustuner;

import android.app.Activity;
import android.content.SharedPreferences;
import android.webkit.WebView;

import com.android.billingclient.api.AcknowledgePurchaseParams;
import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;

import org.json.JSONObject;

import java.util.Collections;
import java.util.List;

/**
 * Nexus Tuner Pro: compra única pela Google Play (Play Billing 8).
 * Produto no Play Console: Monetizar › Produtos únicos › ID "nexus_tuner_pro".
 * O resultado vai para o JavaScript por window.nexusPro({owned, price, available, state}).
 */
class ProBilling {

    static final String PRODUCT_ID = "nexus_tuner_pro";
    private static final String PREFS = "nexus_pro";

    private final Activity act;
    private final WebView web;
    private final SharedPreferences prefs;
    private BillingClient client;
    private ProductDetails product;
    private boolean ready = false;
    private String state = "";

    ProBilling(Activity act, WebView web) {
        this.act = act;
        this.web = web;
        this.prefs = act.getSharedPreferences(PREFS, Activity.MODE_PRIVATE);
    }

    boolean owned() {
        return prefs.getBoolean("owned", false);
    }

    String price() {
        if (product != null && product.getOneTimePurchaseOfferDetails() != null) {
            return product.getOneTimePurchaseOfferDetails().getFormattedPrice();
        }
        return "";
    }

    boolean available() {
        return ready && product != null;
    }

    void start() {
        client = BillingClient.newBuilder(act)
                .setListener(this::onPurchases)
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                .build();
        connect();
    }

    private void connect() {
        client.startConnection(new BillingClientStateListener() {
            @Override
            public void onBillingSetupFinished(BillingResult r) {
                if (r.getResponseCode() != BillingClient.BillingResponseCode.OK) {
                    ready = false;
                    emit();
                    return;
                }
                ready = true;
                queryProduct();
                restore();
            }

            @Override
            public void onBillingServiceDisconnected() {
                ready = false;
            }
        });
    }

    private void queryProduct() {
        QueryProductDetailsParams params = QueryProductDetailsParams.newBuilder()
                .setProductList(Collections.singletonList(
                        QueryProductDetailsParams.Product.newBuilder()
                                .setProductId(PRODUCT_ID)
                                .setProductType(BillingClient.ProductType.INAPP)
                                .build()))
                .build();
        client.queryProductDetailsAsync(params, (r, result) -> {
            List<ProductDetails> list = result.getProductDetailsList();
            if (r.getResponseCode() == BillingClient.BillingResponseCode.OK && !list.isEmpty()) {
                product = list.get(0);
            }
            emit();
        });
    }

    /** Procura compras já feitas com esta conta Google. */
    void restore() {
        if (client == null) return;
        if (!ready) {
            connect();
            return;
        }
        client.queryPurchasesAsync(
                QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build(),
                (r, purchases) -> {
                    if (r.getResponseCode() == BillingClient.BillingResponseCode.OK) {
                        boolean found = false;
                        boolean paid = false;
                        for (Purchase p : purchases) {
                            found |= handle(p);
                            paid |= p.getProducts().contains(PRODUCT_ID)
                                    && p.getPurchaseState() == Purchase.PurchaseState.PURCHASED;
                        }
                        // a Play respondeu e não há compra válida (ex.: reembolso): desliga o Pro.
                        // Sem internet ou com erro não passa por aqui e o Pro continua como estava.
                        if (!paid && owned()) prefs.edit().putBoolean("owned", false).apply();
                        if (!found && "restoring".equals(state)) state = "notfound";
                    }
                    emit();
                });
    }

    /** Abre a tela de compra da Google Play. */
    void buy() {
        act.runOnUiThread(() -> {
            if (!available()) {
                state = "unavailable";
                emit();
                return;
            }
            BillingFlowParams params = BillingFlowParams.newBuilder()
                    .setProductDetailsParamsList(Collections.singletonList(
                            BillingFlowParams.ProductDetailsParams.newBuilder()
                                    .setProductDetails(product)
                                    .build()))
                    .build();
            BillingResult r = client.launchBillingFlow(act, params);
            state = r.getResponseCode() == BillingClient.BillingResponseCode.OK ? "buying" : "error";
            emit();
        });
    }

    void startRestore() {
        state = "restoring";
        emit();
        restore();
    }

    private void onPurchases(BillingResult r, List<Purchase> purchases) {
        int code = r.getResponseCode();
        if (code == BillingClient.BillingResponseCode.OK && purchases != null) {
            for (Purchase p : purchases) handle(p);
        } else if (code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED) {
            restore();
            return;
        } else if (code == BillingClient.BillingResponseCode.USER_CANCELED) {
            state = "";
        } else {
            state = "error";
        }
        emit();
    }

    /** Libera o Pro e confirma a compra (sem confirmar, a Play estorna em 3 dias). */
    private boolean handle(Purchase p) {
        if (!p.getProducts().contains(PRODUCT_ID)) return false;
        if (p.getPurchaseState() == Purchase.PurchaseState.PENDING) {
            state = "pending";
            return true;
        }
        if (p.getPurchaseState() != Purchase.PurchaseState.PURCHASED) return false;
        boolean was = owned();
        prefs.edit().putBoolean("owned", true).apply();
        state = was ? "" : "purchased";
        if (!p.isAcknowledged()) {
            client.acknowledgePurchase(
                    AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.getPurchaseToken()).build(),
                    ack -> { });
        }
        return true;
    }

    String statusJson() {
        try {
            JSONObject o = new JSONObject();
            o.put("owned", owned());
            o.put("price", price());
            o.put("available", available());
            o.put("state", state);
            return o.toString();
        } catch (Exception e) {
            return "{}";
        }
    }

    private void emit() {
        final String js = "window.nexusPro && window.nexusPro(" + statusJson() + ")";
        act.runOnUiThread(() -> web.evaluateJavascript(js, null));
    }

    void end() {
        if (client != null) client.endConnection();
    }
}
