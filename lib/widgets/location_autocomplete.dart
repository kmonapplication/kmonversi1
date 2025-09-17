import 'dart:async';
import 'package:flutter/material.dart';
import 'package:venturepath/models/location.dart';
import 'package:venturepath/services/location_service.dart';

class LocationAutocomplete extends StatefulWidget {
  final String hintText;
  final Location? initialLocation;
  final bool autoFocus;
  final Function(Location?) onLocationSelected;
  final IconData prefixIcon;

  const LocationAutocomplete({
    super.key,
    required this.hintText,
    required this.prefixIcon,
    required this.onLocationSelected,
    this.initialLocation,
    this.autoFocus = false,
  });

  @override
  State<LocationAutocomplete> createState() => _LocationAutocompleteState();
}

class _LocationAutocompleteState extends State<LocationAutocomplete> {
  final TextEditingController _controller = TextEditingController();
  final LocationService _locationService = LocationService();
  List<Location> _suggestions = [];
  bool _showSuggestions = false;
  bool _isLoading = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _controller.text = widget.initialLocation!.name;
    }
    
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(LocationAutocomplete oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update text field when initialLocation changes
    if (widget.initialLocation != oldWidget.initialLocation) {
      if (widget.initialLocation != null) {
        _controller.text = widget.initialLocation!.name;
      } else {
        _controller.clear();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Real-time search triggered on every character typed
  void _onTextChanged() {
    final query = _controller.text.trim();
    
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
        _isLoading = false;
      });
      widget.onLocationSelected(null);
      return;
    }
    
    // Immediate search - no debouncing for instant response
    _performSearch(query);
  }
  
  void _performSearch(String query) async {
    // Show loading state immediately
    setState(() {
      _isLoading = true;
      _showSuggestions = true;
    });
    
    try {
      final suggestions = await _locationService.searchLocations(query);
      
      // Only update if the query hasn't changed while we were searching
      if (mounted && _controller.text.trim() == query) {
        setState(() {
          _suggestions = suggestions;
          _showSuggestions = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error in autocomplete search: $e');
      if (mounted && _controller.text.trim() == query) {
        setState(() {
          _suggestions = [];
          _showSuggestions = true;
          _isLoading = false;
        });
      }
    }
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      // Small delay to allow selection tap to register
      Future.delayed(const Duration(milliseconds: 150), () {
        if (mounted) {
          setState(() {
            _showSuggestions = false;
          });
        }
      });
    } else {
      // Show suggestions when focused if there's text
      if (_controller.text.trim().isNotEmpty) {
        setState(() {
          _showSuggestions = true;
        });
      }
    }
  }

  void _selectLocation(Location location) {
    _controller.text = location.name;
    setState(() {
      _showSuggestions = false; // Hide suggestions immediately
      _suggestions = []; // Clear suggestions
    });
    widget.onLocationSelected(location);
    _focusNode.unfocus(); // Remove focus
  }

  void _clearSelection() {
    _controller.clear();
    setState(() {
      _suggestions = [];
      _showSuggestions = false;
    });
    widget.onLocationSelected(null);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _focusNode.hasFocus 
                  ? Theme.of(context).primaryColor 
                  : Colors.transparent,
              width: 2,
            ),
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            autofocus: widget.autoFocus,
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(color: Colors.grey[600]),
              prefixIcon: Icon(widget.prefixIcon, color: Theme.of(context).primaryColor),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear, color: Colors.grey[600]),
                      onPressed: _clearSelection,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            ),
          ),
        ),
        if (_showSuggestions) ...[
          const SizedBox(height: 4),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: _isLoading 
              ? const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text('Mencari...'),
                      ],
                    ),
                  ),
                )
              : _suggestions.isEmpty 
                ? Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off,
                          color: Colors.grey[400],
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tidak ditemukan "${_controller.text.trim()}"',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Coba ketik: "honda", "gramedia", "mall", dll.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[500],
                            fontSize: 10,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 14,
                              color: Theme.of(context).primaryColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Pilih lokasi (${_suggestions.length})',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _suggestions.length,
                          itemBuilder: (context, index) {
                            final location = _suggestions[index];
                            return LocationSuggestionTile(
                              location: location,
                              onTap: () => _selectLocation(location),
                              query: _controller.text.trim(),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}

class LocationSuggestionTile extends StatelessWidget {
  final Location location;
  final VoidCallback onTap;
  final String? query;
  final bool isPopular;

  const LocationSuggestionTile({
    super.key,
    required this.location,
    required this.onTap,
    this.query,
    this.isPopular = false,
  });

  Widget _buildHighlightedText(String text, String? query, TextStyle? style, BuildContext context) {
    if (query == null || query.isEmpty || !text.toLowerCase().contains(query.toLowerCase())) {
      return Text(text, style: style);
    }

    final queryLower = query.toLowerCase();
    final textLower = text.toLowerCase();
    final startIndex = textLower.indexOf(queryLower);
    
    if (startIndex == -1) {
      return Text(text, style: style);
    }
    
    final beforeMatch = text.substring(0, startIndex);
    final match = text.substring(startIndex, startIndex + query.length);
    final afterMatch = text.substring(startIndex + query.length);
    
    return RichText(
      text: TextSpan(
        style: style,
        children: [
          TextSpan(text: beforeMatch),
          TextSpan(
            text: match,
            style: style?.copyWith(
              fontWeight: FontWeight.bold,
              backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
            ),
          ),
          TextSpan(text: afterMatch),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    IconData getLocationIcon(String type) {
      switch (type) {
        case 'district': case 'city': case 'village': return Icons.location_city;
        case 'landmark': case 'tourism': return Icons.place;
        case 'shopping': case 'shop': return Icons.shopping_bag;
        case 'university': case 'school': return Icons.school;
        case 'hospital': case 'clinic': return Icons.local_hospital;
        case 'park': case 'leisure': return Icons.park;
        case 'market': return Icons.store;
        case 'restaurant': case 'cafe': return Icons.restaurant;
        case 'fuel': return Icons.local_gas_station;
        case 'bank': return Icons.account_balance;
        case 'atm': return Icons.atm;
        case 'pharmacy': return Icons.local_pharmacy;
        case 'post_office': return Icons.mail;
        case 'station': return Icons.train;
        case 'airport': return Icons.flight;
        case 'road': return Icons.route;
        case 'amenity': return Icons.business;
        default: return Icons.place;
      }
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              isPopular ? Icons.history : getLocationIcon(location.type),
              color: Theme.of(context).primaryColor,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHighlightedText(
                    location.name,
                    query,
                    Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontSize: 14,
                    ),
                    context,
                  ),
                  if (location.district.isNotEmpty)
                    Text(
                      location.district,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }
}