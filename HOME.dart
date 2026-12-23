
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ParkingHomePage extends StatefulWidget {
  const ParkingHomePage({super.key});

  @override
  State<ParkingHomePage> createState() =>
      _ParkingHomePageState();
}

class _ParkingHomePageState extends State<ParkingHomePage> {
  final TextEditingController nameController =
  TextEditingController();

  final TextEditingController plateController =
  TextEditingController();

  final TextEditingController daysController =
  TextEditingController();

  final int dailyRate = 2;

  String? selectedBookingId;

  double totalAmount = 0;

  bool isEditing = false;
  bool isSaving = false;

  CollectionReference<Map<String, dynamic>>? get bookingsCollection {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return null;
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('bookings');
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void startNewBooking() {
    nameController.clear();
    plateController.clear();
    daysController.clear();

    setState(() {
      selectedBookingId = null;
      totalAmount = 0;
      isEditing = true;
    });
  }

  void calculateAmount() {
    final days = int.tryParse(daysController.text.trim());

    if (days == null || days <= 0) {
      showMessage('Enter a valid number of days');
      return;
    }

    setState(() {
      totalAmount = (days * dailyRate).toDouble();
    });
  }

  Future<void> insertRecord() async {
    final name = nameController.text.trim();
    final plate = plateController.text.trim();
    final days = int.tryParse(daysController.text.trim());

    if (name.isEmpty || plate.isEmpty ||
        daysController.text.trim().isEmpty) {
      showMessage('Please fill all fields');
      return;
    }

    if (days == null || days <= 0) {
      showMessage('Enter a valid number of days');
      return;
    }

    if (selectedBookingId != null) {
      showMessage('Select NEW BOOKING before inserting');
      return;
    }

    final collection = bookingsCollection;

    if (collection == null) {
      showMessage('Please login first');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await collection.add({
        'name': name,
        'plate': plate,
        'days': days,
        'amount': days * dailyRate,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      resetFields();
      showMessage('Booking added successfully');

    } on FirebaseException catch (e) {
      showMessage('Insert failed: ${e.message ?? e.code}');

    } catch (e) {
      showMessage('Something went wrong while adding booking');

    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Future<void> updateRecord() async {
    final bookingId = selectedBookingId;

    if (bookingId == null) {
      showMessage('Select a booking first');
      return;
    }

    final name = nameController.text.trim();
    final plate = plateController.text.trim();
    final days = int.tryParse(daysController.text.trim());

    if (name.isEmpty || plate.isEmpty ||
        daysController.text.trim().isEmpty) {
      showMessage('Please fill all fields');
      return;
    }

    if (days == null || days <= 0) {
      showMessage('Enter a valid number of days');
      return;
    }

    final collection = bookingsCollection;

    if (collection == null) {
      showMessage('Please login first');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await collection.doc(bookingId).update({
        'name': name,
        'plate': plate,
        'days': days,
        'amount': days * dailyRate,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      resetFields();
      showMessage('Booking updated successfully');

    } on FirebaseException catch (e) {
      showMessage('Update failed: ${e.message ?? e.code}');

    } catch (e) {
      showMessage('Something went wrong while updating booking');

    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Future<void> deleteRecord(String bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Booking'),
          content: const Text(
            'Are you sure you want to delete this booking?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'DELETE',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final collection = bookingsCollection;

    if (collection == null) {
      showMessage('Please login first');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await collection.doc(bookingId).delete();

      if (!mounted) return;

      if (selectedBookingId == bookingId) {
        resetFields();
      }

      showMessage('Booking deleted successfully');

    } on FirebaseException catch (e) {
      showMessage('Delete failed: ${e.message ?? e.code}');

    } catch (e) {
      showMessage('Something went wrong while deleting booking');

    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  void selectRecord(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final booking = document.data();

    setState(() {
      selectedBookingId = document.id;

      nameController.text =
          booking['name']?.toString() ?? '';

      plateController.text =
          booking['plate']?.toString() ?? '';

      daysController.text =
          booking['days']?.toString() ?? '';

      final amount = booking['amount'];

      totalAmount =
      amount is num ? amount.toDouble() : 0;

      isEditing = true;
    });
  }

  void resetFields() {
    nameController.clear();
    plateController.clear();
    daysController.clear();

    setState(() {
      selectedBookingId = null;
      totalAmount = 0;
      isEditing = false;
    });
  }

  Future<void> closeApplication() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
            (route) => false,
      );

    } catch (e) {
      showMessage('Unable to sign out. Please try again.');
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    plateController.dispose();
    daysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('SmartPark'),
        ),
        body: const Center(
          child: Text('Please login to manage bookings'),
        ),
      );
    }

    final collection = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('bookings');

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SmartPark - Parking Management System',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.blue.shade900,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Parking Booking Management',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: nameController,
              enabled: isEditing && !isSaving,
              decoration: const InputDecoration(
                labelText: 'Customer Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: plateController,
              enabled: isEditing && !isSaving,
              decoration: const InputDecoration(
                labelText: 'Vehicle Plate Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.directions_car),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: daysController,
              enabled: isEditing && !isSaving,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Number of Parking Days',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
              ),
            ),

            const SizedBox(height: 20),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton(
                  onPressed: isSaving ? null : startNewBooking,
                  child: const Text('NEW BOOKING'),
                ),

                ElevatedButton(
                  onPressed: isEditing &&
                      selectedBookingId == null &&
                      !isSaving
                      ? insertRecord
                      : null,
                  child: const Text('INSERT'),
                ),

                ElevatedButton(
                  onPressed: isEditing &&
                      selectedBookingId != null &&
                      !isSaving
                      ? updateRecord
                      : null,
                  child: const Text('UPDATE'),
                ),

                ElevatedButton(
                  onPressed: isEditing && !isSaving
                      ? calculateAmount
                      : null,
                  child: const Text('CALCULATE'),
                ),

                ElevatedButton(
                  onPressed: isSaving ? null : resetFields,
                  child: const Text('RESET'),
                ),

                ElevatedButton(
                  onPressed: isSaving ? null : closeApplication,
                  child: const Text('CLOSE'),
                ),
              ],
            ),

            const SizedBox(height: 20),

            if (isSaving)
              const Center(
                child: CircularProgressIndicator(),
              ),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.payments,
                  color: Colors.green,
                ),
                title: const Text('Total Parking Amount'),
                subtitle: Text(
                  'OMR ${totalAmount.toStringAsFixed(3)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'REPORT VIEW - All Bookings',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: collection.snapshots(),

              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading bookings: ${snapshot.error}',
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final documents = snapshot.data?.docs ?? [];

                if (documents.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No bookings available'),
                    ),
                  );
                }

                return Column(
                  children: documents.map((document) {
                    final booking = document.data();

                    final amount = booking['amount'];

                    final amountValue = amount is num
                        ? amount.toDouble()
                        : 0.0;

                    return Card(
                      child: ListTile(
                        selected:
                        selectedBookingId == document.id,

                        onTap: () {
                          selectRecord(document);
                        },

                        title: Text(
                          booking['name']?.toString() ?? '',
                        ),

                        subtitle: Text(
                          'Plate: ${booking['plate']}\n'
                              'Days: ${booking['days']} | '
                              'Amount: OMR ${amountValue.toStringAsFixed(3)}',
                        ),

                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.red,
                          ),
                          onPressed: isSaving
                              ? null
                              : () => deleteRecord(document.id),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
