import 'package:flutter/material.dart';

class PaymentPage extends StatefulWidget {
  final VoidCallback onPaymentSuccess;

  const PaymentPage({super.key, required this.onPaymentSuccess});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String selectedPlan = "monthly";
  String selectedMethod = "visa";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.green,
        title: const Text("Upgrade to Premium"),
        centerTitle: true,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: ElevatedButton(
            onPressed: () {
              widget.onPaymentSuccess();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              minimumSize: const Size(double.infinity, 55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              "Confirm Payment",
              style: TextStyle(fontSize: 18, color: Colors.white),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ========= HEADER =========
            Center(
              child: Column(
                children: const [
                  Icon(Icons.workspace_premium, size: 100, color: Colors.green),
                  SizedBox(height: 10),
                  Text(
                    "Premium Subscription",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Unlock all premium features & AI Chef",
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                  SizedBox(height: 25),
                ],
              ),
            ),

            /// ========= PLANS =========
            const Text(
              "Choose a Plan",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            planCard(
              title: "Monthly Plan",
              subtitle: "30 Days Premium Access",
              price: "199 EGP / Month",
              id: "monthly",
            ),

            planCard(
              title: "Yearly Plan",
              subtitle: "365 Days Premium Access",
              price: "1999 EGP / Year",
              id: "yearly",
            ),

            const SizedBox(height: 25),

            /// ========= PAYMENT METHOD =========
            const Text(
              "Payment Method",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            paymentMethod(
              name: "Visa",
              id: "visa",
              icon: Icons.credit_card,
            ),

            paymentMethod(
              name: "MasterCard",
              id: "mastercard",
              icon: Icons.payment,
            ),

            paymentMethod(
              name: "Vodafone Cash",
              id: "vodafone",
              icon: Icons.phone_android,
            ),

            paymentMethod(
              name: "Google Pay",
              id: "gpay",
              icon: Icons.account_balance_wallet,
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------ PLan Card ----------------------------
  Widget planCard(
      {required String title,
      required String subtitle,
      required String price,
      required String id}) {
    bool isSelected = selectedPlan == id;

    return GestureDetector(
      onTap: () => setState(() => selectedPlan = id),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? Colors.green : Colors.grey,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                Text(subtitle,
                    style:
                        const TextStyle(fontSize: 14, color: Colors.black54)),
                const SizedBox(height: 5),
                Text(price,
                    style: const TextStyle(
                        fontSize: 15,
                        color: Colors.green,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------ Payment Method Card ----------------------------
  Widget paymentMethod(
      {required String name, required String id, required IconData icon}) {
    bool isSelected = selectedMethod == id;

    return GestureDetector(
      onTap: () => setState(() => selectedMethod = id),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected ? Colors.green.shade50 : Colors.white,
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 35, color: isSelected ? Colors.green : Colors.black54),
            const SizedBox(width: 15),
            Text(
              name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Icon(
              isSelected ? Icons.check_circle : Icons.circle_outlined,
              color: isSelected ? Colors.green : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
