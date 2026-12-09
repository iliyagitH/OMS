clear; clc; close all;

N = 10;
fs = 1000;

% 1) Ввод имени и фамилии латиницей
text_in = input('Имя и фамилию латиницей: ', 's');

% 2) ASCII-кодирование
bits_data = ascii_encode(text_in);
L = length(bits_data);

figure;
stairs(bits_data);
ylim([-0.2 1.2]); grid on;
title('2) Биты данных (ASCII)');

% 3) Вычисление CRC (вариант 12: x^7 + x^6 + x^4 + x^3 + x^2 + x)
crc_poly = [1 1 0 1 1 1 1 0];
M = length(crc_poly) - 1;

crc_bits = calc_crc(bits_data, crc_poly);
disp('CRC:');
disp(crc_bits);

bits_with_crc = [bits_data, crc_bits];

% 4) Последовательность Голда + сборка пакета
x_init = [0 1 1 0 0]; % 12
y_init = [1 0 0 1 1]; % 19
G = 31;

gold_bits = make_gold(x_init, y_init, G);
packet = [gold_bits, bits_with_crc];

figure;
stairs(packet);
ylim([-0.2 1.2]); grid on;
title('4) Голд + данные + CRC');

% 5) Преобразование бит во временные отсчеты (N отсчетов на бит)
tx_samples = repelem(packet, N);
len_tx = length(tx_samples);

figure;
plot(tx_samples);
ylim([-0.2 1.2]); grid on;
title('5) Временные отсчеты сигнала');

% 6) Вставка в нулевой массив длиной 2*N*(L+M+G)
Signal = zeros(1, 2 * len_tx);
shift_in = input(['Введите сдвиг от 0 до ' num2str(len_tx) ': ']);
Signal(shift_in + 1 : shift_in + len_tx) = tx_samples;

figure;
plot(Signal);
ylim([-0.2 1.2]); grid on;
title('6) Массив Signal');

% 7) Добавление нормального шума (mu = 0, sigma с клавиатуры)
sigma = input('Введите sigma (например 0.2): ');
noise = sigma * randn(1, length(Signal));
rx_signal = Signal + noise;

figure;
plot(rx_signal);
grid on;
title('7) Зашумленный принятый сигнал');

% 8) Корреляционный приемник: поиск начала синхросигнала
[start_idx, corr_vals] = find_sync_start(rx_signal, gold_bits, N);
fprintf('Начало синхросигнала: отсчет %d (сдвиг = %d)\n', start_idx, start_idx - 1);

figure;
plot(0:length(corr_vals)-1, corr_vals);
grid on;
xlabel('Номер отсчета'); ylabel('Корреляция');
title('8) Результат корреляционного приема');

rx_synced = rx_signal(start_idx : end);

% 9) Детектирование символов (порог P = N/2)
P = N / 2;
rx_bits = detect_bits(rx_synced, N, L + M + G, P);

% 10) Удаление G бит последовательности Голда
rx_no_gold = rx_bits(G + 1 : end);

% 11) Проверка CRC
rem_rx = check_crc(rx_no_gold, crc_poly);
if all(rem_rx == 0)
    disp('CRC: ошибок нет');

    % 12) Удаление CRC и ASCII-декодирование
    rx_data_bits = rx_no_gold(1 : end - M);
    text_out = ascii_decode(rx_data_bits);
    disp('Восстановленный текст:');
    disp(text_out);
else
    disp('CRC: обнаружена ошибка!');
end

% 13) Спектры передаваемого и принимаемого сигналов
N_fft = length(Signal);
f = (-N_fft/2 : N_fft/2 - 1) * (fs / N_fft);

figure;
subplot(2, 1, 1);
plot(f, abs(fftshift(fft(Signal))) / N_fft);
ylim([0 0.06]); grid on; title('Спектр передаваемого сигнала');
xlabel('Частота, Гц'); ylabel('Амплитуда');

subplot(2, 1, 2);
plot(f, abs(fftshift(fft(rx_signal))) / N_fft);
ylim([0 0.06]); grid on; title('Спектр принимаемого сигнала');
xlabel('Частота, Гц'); ylabel('Амплитуда');

% Спектры для коротких (N/2), средних (N) и длинных (2*N) символов
sig_short  = repelem(packet, N / 2);
sig_medium = repelem(packet, N);
sig_long   = repelem(packet, 2 * N);

N_cmp = length(sig_long);
f_cmp = (-N_cmp/2 : N_cmp/2 - 1) * (fs / N_cmp);

% Вычитаем среднее, чтобы постоянная составляющая в 0 Гц не сплющила график
S_short  = abs(fftshift(fft(sig_short  - mean(sig_short),  N_cmp)));
S_medium = abs(fftshift(fft(sig_medium - mean(sig_medium), N_cmp)));
S_long   = abs(fftshift(fft(sig_long   - mean(sig_long),   N_cmp)));

figure;
plot(f_cmp, S_short / max(S_short), 'r'); hold on;
plot(f_cmp, S_medium / max(S_medium), 'b');
plot(f_cmp, S_long / max(S_long), 'g');
grid on;
xlabel('Частота, Гц'); ylabel('Амплитуда');
title('Спектры для разной длительности символов');
legend('Короткие (N/2)', 'Средние (N)', 'Длинные (2N)');

% Функции

function bits = ascii_encode(str)
    bits = [];
    for i = 1:length(str)
        b = dec2bin(str(i), 8) - '0';
        bits = [bits, b];
    end
end

function str = ascii_decode(bits)
    str = '';
    for i = 1:8:length(bits)
        b = char(bits(i : i + 7) + '0');
        str = [str, char(bin2dec(b))];
    end
end

function rem_bits = calc_crc(data, poly)
    M = length(poly) - 1;
    buf = [data, zeros(1, M)];
    for i = 1:length(data)
        if buf(i) == 1
            buf(i : i + M) = xor(buf(i : i + M), poly);
        end
    end
    rem_bits = buf(end - M + 1 : end);
end

function rem_bits = check_crc(data_with_crc, poly)
    M = length(poly) - 1;
    buf = data_with_crc;
    for i = 1:(length(data_with_crc) - M)
        if buf(i) == 1
            buf(i : i + M) = xor(buf(i : i + M), poly);
        end
    end
    rem_bits = buf(end - M + 1 : end);
end

function seq = make_gold(x, y, G)
    seq = zeros(1, G);
    for t = 1:G
        seq(t) = xor(x(5), y(5));
        new_x = xor(x(2), x(5)); % x2 XOR x5
        new_y = xor(y(2), y(5)); % y2 XOR y5
        x = [new_x, x(1:4)];
        y = [new_y, y(1:4)];
    end
end

function [start_idx, corr_vals] = find_sync_start(rx_signal, gold_bits, N)
    gold_bipolar = 2 * repelem(gold_bits, N) - 1;
    sync_len = length(gold_bipolar);
    max_k = length(rx_signal) - sync_len + 1;
    corr_vals = zeros(1, max_k);
    norm_g = sqrt(sum(gold_bipolar.^2));
    for k = 1:max_k
        window = rx_signal(k : k + sync_len - 1) - 0.5;
        norm_w = sqrt(sum(window.^2));
        corr_vals(k) = sum(window .* gold_bipolar) / (norm_w * norm_g);
    end
    [~, start_idx] = max(corr_vals);
end

function bits = detect_bits(samples, N, num_bits, P)
    bits = zeros(1, num_bits);
    for i = 1:num_bits
        block = samples((i - 1) * N + 1 : i * N);
        if sum(block) > P
            bits(i) = 1;
        else
            bits(i) = 0;
        end
    end
end