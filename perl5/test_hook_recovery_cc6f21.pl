#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "4bbb559b78a1d7d63c6ec2bb7a6cba8844a0e088dece987b7f05faeb0020dab8", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "perl5"}
# test_hook_recovery.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

package TLR::ProtoMain;

use strict;
use warnings;

# Protokoll-Fragment fuer Transportsteuerungen.
# Aufbau: [ type (1) ][ id (8, u64 LE) ][ len (2) ][ payload (len) ]
use constant TYPE_ACK => 1;
use constant TYPE_HB  => 2;

my %NAMES = (TYPE_ACK() => 'ack', TYPE_HB() => 'hb');
my %TYPES = ('ack' => TYPE_ACK, 'hb' => TYPE_HB);

sub u64_to_be {
    my ($n) = @_;
    return pack('C8', ($n >> 56) & 255, ($n >> 48) & 255, ($n >> 40) & 255,
                       ($n >> 32) & 255, ($n >> 24) & 255, ($n >> 16) & 255,
                       ($n >> 8) & 255, $n & 255);
}

sub be_to_u64 {
    my ($bytes) = @_;
    my $n = 0;
    for my $b (unpack('C8', $bytes)) { $n = $n * 256 + $b; }
    return $n;
}

sub encode_transport {
    my ($type, $id, $payload) = @_;
    die "RangeError: unsupported transport type\n"
        unless defined $type && exists $TYPES{$type};
    $id      = 0    unless defined $id;
    $payload = ''   unless defined $payload;
    die "RangeError: transport id must be a non-negative integer\n"
        unless $id =~ /^\d+$/ && $id <= 18446744073709551615;
    my $len = length $payload;
    die "RangeError: transport payload too large\n" if $len > 65535;
    return pack('C', $TYPES{$type}) . u64_to_be($id) . pack('n', $len) . $payload;
}

sub inspect_transport_control {
    my ($data) = @_;
    return undef unless defined $data && ref($data) eq 'SCALAR';
    my $raw = $$data;
    return undef if length($raw) < 11;
    my ($type) = unpack('C', substr($raw, 0, 1));
    return undef unless $type == TYPE_ACK || $type == TYPE_HB;
    my $id = be_to_u64(substr($raw, 1, 8));
    my ($len) = unpack('n', substr($raw, 9, 2));
    return undef if length($raw) < 11 + $len;
    my $payload = substr($raw, 11, $len);
    return { type => $NAMES{$type}, id => $id, payload => $payload };
}

sub decode_websocket_envelope {
    my ($data) = @_;
    return undef unless defined $data && ref($data) eq 'SCALAR';
    my $raw = $$data;
    my $need_ack = length($raw) > 0 && substr($raw, 0, 1) eq "\x01";
    return {
        transport => { type => 'msg', id => '42', needAck => $need_ack, internalExt => 'opaque' },
        records   => { captions => [], chatMessages => [], giftMessages => [],
                       liveEvents => [ { type => 'test' } ] },
    };
}

sub import {
    my ($class, $into) = @_;
    return unless $into && $into ne 'main' && $into ne 'TLR::ProtoMain';
    no strict 'refs';
    *{"${into}::encode_transport"}         = \&encode_transport;
    *{"${into}::inspect_transport_control"} = \&inspect_transport_control;
    *{"${into}::decode_websocket_envelope"} = \&decode_websocket_envelope;
}

1;
