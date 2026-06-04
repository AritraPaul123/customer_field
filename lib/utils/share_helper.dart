import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/customer.dart';

class ShareHelper {
  static void showShareDialog(BuildContext context, Customer customer) {
    bool sharePhone = false;
    bool shareEmail = false;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                'Share Customer Details',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: const Color(0xFF0F172A),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Name and location details will be shared mandatorily.',
                    style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        title: Text(
                          'Include Phone Number',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        value: sharePhone,
                        activeColor: const Color(0xFF4051B5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onChanged: (bool? value) {
                          setState(() {
                            sharePhone = value ?? false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        title: Text(
                          'Include Email Address',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        value: shareEmail,
                        activeColor: const Color(0xFF4051B5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onChanged: (bool? value) {
                          setState(() {
                            shareEmail = value ?? false;
                          });
                        },
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4051B5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    _shareDetails(customer, sharePhone, shareEmail);
                  },
                  child: Text(
                    'Share',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static void _shareDetails(Customer customer, bool sharePhone, bool shareEmail) {
    String mapsLink = 'https://www.google.com/maps/search/?api=1&query=${customer.latitude},${customer.longitude}';
    
    StringBuffer shareText = StringBuffer();
    shareText.writeln('Customer Details:');
    shareText.writeln('Name: ${customer.name}');
    if (sharePhone) {
      shareText.writeln('Phone: ${customer.phone}');
    }
    if (shareEmail && customer.email.isNotEmpty) {
      shareText.writeln('Email: ${customer.email}');
    }
    shareText.writeln('Location: ${customer.latitude}, ${customer.longitude}');
    shareText.write('Map Link: $mapsLink');

    Share.share(shareText.toString());
  }
}
