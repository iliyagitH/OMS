#include <iostream>
#include <cstdlib>
#include <ctime>

using namespace std;

// Вычисление CRC (передатчик): добавляем 7 нулей и делим на poly через XOR
void calc_crc(int data[], int N, int poly[], int crc[]) {
    int buf[300];

    for (int i = 0; i < N; i++) {
        buf[i] = data[i];
    }
    for (int i = 0; i < 7; i++) {
        buf[N + i] = 0;
    }

    for (int i = 0; i < N; i++) {
        if (buf[i] == 1) {
            for (int j = 0; j < 8; j++) {
                buf[i + j] = buf[i + j] ^ poly[j];
            }
        }
    }

    for (int i = 0; i < 7; i++) {
        crc[i] = buf[N + i];
    }
}

// Проверка пакета (приемник): делим пакет (данные + CRC) на poly
void check_crc(int packet[], int N, int poly[], int rem[]) {
    int buf[300];

    for (int i = 0; i < N + 7; i++) {
        buf[i] = packet[i];
    }

    for (int i = 0; i < N; i++) {
        if (buf[i] == 1) {
            for (int j = 0; j < 8; j++) {
                buf[i + j] = buf[i + j] ^ poly[j];
            }
        }
    }

    for (int i = 0; i < 7; i++) {
        rem[i] = buf[N + i];
    }
}

// Проверка: есть ли ошибка (хоть одна 1 в остатке)
int has_error(int rem[]) {
    for (int i = 0; i < 7; i++) {
        if (rem[i] == 1) {
            return 1;
        }
    }
    return 0;
}

// Вывод массива бит
void print_bits(int a[], int len) {
    for (int i = 0; i < len; i++) {
        cout << a[i];
    }
    cout << endl;
}

int main() {
    srand(time(0));

    // Вариант 12: G = x^7 + x^6 + x^4 + x^3 + x^2 + x -> 11011110 (8 бит, CRC = 7 бит)
    int poly[8] = {1, 1, 0, 1, 1, 1, 1, 0};

    cout << "Вариант 12, Полином G: ";
    print_bits(poly, 8);
    cout << endl;

    // Пункты 1-3: N = 20 + 12 = 32 бита
    int N1 = 32;
    int data1[32];
    int crc1[7];
    int packet1[39];
    int rem1[7];

    for (int i = 0; i < N1; i++) {
        data1[i] = rand() % 2;
    }

    calc_crc(data1, N1, poly, crc1);

    // Склеиваем данные и CRC в один пакет
    for (int i = 0; i < N1; i++) {
        packet1[i] = data1[i];
    }
    for (int i = 0; i < 7; i++) {
        packet1[N1 + i] = crc1[i];
    }

    check_crc(packet1, N1, poly, rem1);

    cout << " Пункты 1-3 (N = 32 бита" << endl;
    cout << "Данные:     ";
    print_bits(data1, N1);
    cout << "CRC:        ";
    print_bits(crc1, 7);
    cout << "Пакет+CRC:  ";
    print_bits(packet1, N1 + 7);
    cout << "Остаток RX: ";
    print_bits(rem1, 7);
    if (has_error(rem1) == 1) {
        cout << "Статус:     ОШИБКА обнаружена!" << endl;
    } else {
        cout << "Статус:     Ошибок нет." << endl;
    }
    cout << endl;

    // Пункт 4: N = 250 бит
    int N2 = 250;
    int data2[250];
    int crc2[7];
    int packet2[257];
    int rem2[7];

    for (int i = 0; i < N2; i++) {
        data2[i] = rand() % 2;
    }

    calc_crc(data2, N2, poly, crc2);

    for (int i = 0; i < N2; i++) {
        packet2[i] = data2[i];
    }
    for (int i = 0; i < 7; i++) {
        packet2[N2 + i] = crc2[i];
    }

    check_crc(packet2, N2, poly, rem2);

    cout << " Пункт 4 (N = 250 бит)  " << endl;
    cout << "Данные:     ";
    print_bits(data2, N2);
    cout << "CRC:        ";
    print_bits(crc2, 7);
    cout << "Пакет+CRC:  ";
    print_bits(packet2, N2 + 7);
    cout << "Остаток RX: ";
    print_bits(rem2, 7);
    if (has_error(rem2) == 1) {
        cout << "Статус:     ОШИБКА обнаружена!" << endl;
    } else {
        cout << "Статус:     Ошибок нет." << endl;
    }
    cout << endl;

    // Пункт 5: по очереди искажаем по 1 биту (всего 257 итераций)
    int detected = 0;
    int missed = 0;
    int bad_packet[257];
    int rem[7];

    for (int i = 0; i < N2 + 7; i++) {
        // Копируем пакет
        for (int k = 0; k < N2 + 7; k++) {
            bad_packet[k] = packet2[k];
        }

        // Инвертируем i-й бит (0 -> 1, 1 -> 0)
        if (bad_packet[i] == 0) {
            bad_packet[i] = 1;
        } else {
            bad_packet[i] = 0;
        }

        check_crc(bad_packet, N2, poly, rem);

        if (has_error(rem) == 1) {
            detected++;
        } else {
            missed++;
        }
    }

    cout << " Пункт 5 (искажение по 1 биту, 257 итераций)" << endl;
    cout << "Обнаружено ошибок: " << detected << endl;
    cout << "Не обнаружено:     " << missed << endl;
    cout << endl;

    return 0;
}